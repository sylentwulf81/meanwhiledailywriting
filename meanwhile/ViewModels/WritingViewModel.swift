// Ensure PromptGenre.swift is included in your target! If you see "Cannot find type 'PromptGenre' in scope", check that 'PromptGenre.swift' is part of your app target (File Inspector > Target Membership). No explicit import is necessary if it's in the same module.

import Foundation
import SwiftUI
import Combine
import FoundationModels
// Ensure PromptGenre.swift is included in your target.

@MainActor
class WritingViewModel: ObservableObject {
    // Initial cloud sync is now manual or triggered by explicit user action to avoid CloudKit throttling.
    @Published var currentPrompt: String = ""
    @Published var isCurrentPromptAIGenerated: Bool = false
    @Published var isGeneratingPrompt: Bool = false
    
    @Published var editingEntry: WritingEntry?
    @Published var selectedGenre: PromptGenre = .personal
    @Published var entries: [WritingEntry] = []
    
    @AppStorage("writingMode") var writingMode: WritingEntry.WritingMode = .dailyHabit
    @AppStorage("minimumWordCountValue") var minimumWordCountValue: Int = 100
    @AppStorage("useCloudStorage") private var _useCloudStorage: Bool = true
    // Preview mode removed
    @AppStorage("disableWritingLockout") private var disableWritingLockout: Bool = false
    
    // Public computed property providing a binding
    public var useCloudSyncBinding: Binding<Bool> {
        Binding(
            get: { self._useCloudStorage },
            set: { self._useCloudStorage = $0 }
        )
    }
    
    // Public simple getter
    public var useCloudSync: Bool {
        _useCloudStorage
    }
    
    // Dependencies - marked private let
    private let cloudKitManager: CloudKitManager
    private let promptManager = PromptManager.shared
    nonisolated private let entryStore: EntryStore
    private let habitsManager: HabitsManager
    private let achievementsManager: AchievementsManager
    private let notificationManager: NotificationManager
    private let calendar = Calendar.current
    
    // Nonisolated accessor methods for properties needed in nonisolated contexts
    nonisolated private var nonisolatedUseCloudStorage: Bool {
        return UserDefaults.standard.bool(forKey: "useCloudStorage")
    }
    
    // Preview mode accessor removed
    
    private var entriesLoadTask: Task<Void, Never>?
    
    // Add published properties for UI feedback
    @Published var isBackingUp: Bool = false
    @Published var isRestoring: Bool = false
    @Published var showBackupSuccess: Bool = false
    @Published var showRestoreError: Bool = false
    @Published var backupSuccessMessage: String = ""
    @Published var restoreErrorMessage: String = ""
    @Published var showCloudWarning: Bool = false // Add this if needed for the warning alert
    
    // MARK: - CloudKit Sync Lockout Control
    // Added to prevent excessive CloudKit writes and throttling
    private var lastCloudSyncDate: Date? = nil
    private let minCloudSyncInterval: TimeInterval = 120 // seconds (2 minutes lockout)
    
    private func shouldSyncToCloud() -> Bool {
        guard let last = lastCloudSyncDate else { return true }
        return Date().timeIntervalSince(last) > minCloudSyncInterval
    }
    
    private func markCloudSynced() {
        lastCloudSyncDate = Date()
    }
    
    init(entryStore: EntryStore = .shared,
         cloudKitManager: CloudKitManager = .shared,
         habitsManager: HabitsManager = .shared,
         achievementsManager: AchievementsManager = .shared,
         notificationManager: NotificationManager = .shared) {
        
        // Store injected dependencies
        self.entryStore = entryStore // entryStore remains nonisolated as it's passed
        self.cloudKitManager = cloudKitManager
        self.habitsManager = habitsManager
        self.achievementsManager = achievementsManager
        self.notificationManager = notificationManager
        
        // Setup observers - @MainActor ensures this runs on main thread
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDataReset),
            name: Notification.Name("AppDataReset"),
            object: nil
        )
        
        // Initial data loading
        self.entries = entryStore.entries // Access nonisolated store is okay here
        Task {
            // Load initial prompt
            do {
                try await self.loadPrompt()
            } catch {
                print("Initial prompt load error: \(error.localizedDescription)")
            }
            // Intentionally NOT syncing to CloudKit on launch to reduce server load and avoid throttling.
            // Cloud sync should be triggered manually or by explicit user action.
        }
    }
    
    deinit {
        entriesLoadTask?.cancel()
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc private func handleAppDataReset() {
        Task { @MainActor in
            await clearEntries()
        }
    }
    
    // MARK: - Writing Status
    
    var hasWrittenToday: Bool {
        // If writing lockout is disabled in developer settings, always return false
        if disableWritingLockout || writingMode == .storyteller {
            return false
        }
        
        // Check cached value
        return UserDefaults.standard.bool(forKey: "hasDailyHabitEntryForToday") || hasDailyHabitEntryForToday()
    }
    
    private func loadPrompt() async throws {
        // Only load if we don't have a current prompt
        if currentPrompt.isEmpty {
            currentPrompt = "This is a generic placeholder prompt."
            isCurrentPromptAIGenerated = true // All prompts are now AI-generated
        }
    }
    
    // MARK: - Cloud Sync
    
    func syncWithCloud() async throws {
        guard useCloudSync else {
            print("ℹ️ Cloud sync skipped - cloud storage disabled")
            return
        }
        
        do {
            print("📱 Starting cloud sync...")
            let cloudEntries = try await cloudKitManager.fetchEntries()
            
            // Move merging, deduplication, and sorting off main thread to improve UI responsiveness
            // This prevents blocking the main actor for prolonged operations
            try await Task.detached(priority: .userInitiated) {
                // Create a dictionary of entries by ID for easier lookup
                var entryDict = [UUID: WritingEntry]()
                
                // First add all local entries to the dictionary
                for entry in await self.entries {
                    entryDict[entry.id] = entry
                }
                
                // Track changed entries for detailed logging
                var updatedEntries = 0
                var addedEntries = 0
                
                // Then merge with cloud entries, preferring cloud versions for most properties
                // but preserving local favorite status when different
                for cloudEntry in cloudEntries {
                    if let existingEntry = entryDict[cloudEntry.id] {
                        // Preserve local favorite status if different
                        var entryToUpdate = cloudEntry // Create mutable copy
                        if existingEntry.isFavorite != entryToUpdate.isFavorite {
                            entryToUpdate.isFavorite = existingEntry.isFavorite // Update the copy

                            // Update the cloud with local favorite status
                            Task {
                                try? await self.cloudKitManager.updateEntry(entryToUpdate)
                            }
                        }
                        // Update dictionary with the potentially modified entry
                        entryDict[cloudEntry.id] = entryToUpdate
                        updatedEntries += 1
                    } else {
                        addedEntries += 1
                        // Add the new cloud entry to the dictionary
                        entryDict[cloudEntry.id] = cloudEntry
                    }
                }
                
                let sortedEntries = Array(entryDict.values).sorted { $0.date > $1.date }
                
                // Capture current entry IDs before updating for change detection
                let oldEntryIDs = Set(await MainActor.run { self.entries.map { $0.id } })
                
                // Update entries on the main actor once processing is done
                await MainActor.run {
                    self.entries = sortedEntries
                }
                
                // Capture new entry IDs after update
                let newEntryIDs = Set(await MainActor.run { self.entries.map { $0.id } })
                
                // POSTING THE NOTIFICATION HERE WAS CAUSING AN INFINITE REFRESH LOOP.
                // The UI already observes the @Published `entries` array, so this is not needed.
                //
                // if oldEntryIDs != newEntryIDs {
                //     NotificationCenter.default.post(name: Notification.Name("EntriesShouldRefresh"), object: nil)
                // }
                
                // Continue with updating local store and uploading new entries on main actor
                await MainActor.run {
                    // Save to local store while avoiding duplicates
                    for entry in self.entries {
                        self.entryStore.updateEntry(entry)
                    }
                }
                
                // Upload any new local entries that don't exist in the cloud
                var uploadedEntries = 0
                for entry in await MainActor.run { self.entries } {
                    if !cloudEntries.contains(where: { $0.id == entry.id }) {
                        do {
                            try await self.cloudKitManager.updateEntry(entry) // Use updateEntry instead of saveEntry
                            uploadedEntries += 1
                        } catch {
                            print("❌ Error saving entry to cloud: \(error.localizedDescription)")
                            continue
                        }
                    }
                }
                
                print("📱 Sync complete - Updated: \(updatedEntries), Added: \(addedEntries), Uploaded: \(uploadedEntries)")
            }.value
        } catch {
            print("❌ Error syncing with cloud: \(error.localizedDescription)")
            await MainActor.run {
                entries = entryStore.entries
            }
            throw error
        }
    }
    
    // MARK: - Entry Management
    
    // Add a public accessor for entryStore
    nonisolated var accessEntryStore: EntryStore {
        return entryStore
    }
    
    func setEditingEntry(_ entry: WritingEntry) {
        editingEntry = entry
    }
    
    @MainActor
    func addEntry(_ entry: WritingEntry) async throws {
        // Uses self.entryStore
        entryStore.saveEntry(entry)

        // 2. Directly update the @Published entries array
        // Check if entry already exists (e.g., from a rapid double-save attempt)
        if !entries.contains(where: { $0.id == entry.id }) {
            // Insert at the beginning assuming descending sort
            entries.insert(entry, at: 0)
            // Ensure the list remains sorted (optional, if insertion logic guarantees order)
            // entries.sort { $0.date > $1.date }
        } else {
            // Optionally update the existing entry in the array if needed
            if let index = entries.firstIndex(where: { $0.id == entry.id }) {
                entries[index] = entry
            }
        }
        
        // Notify observers that entries have been refreshed after adding a new entry
        NotificationCenter.default.post(name: Notification.Name("EntriesShouldRefresh"), object: nil)

        // 3. Sync to CloudKit (background)
        if useCloudSync && shouldSyncToCloud() {
            Task { // CloudKit sync in background
                do {
                    // Uses self.cloudKitManager
                    try await cloudKitManager.saveEntry(entry)
                    markCloudSynced()
                    print("✅ Synced to CloudKit (with lockout)")
                } catch {
                    print("❌ Error saving entry to CloudKit from ViewModel: \(error.localizedDescription)")
                }
            }
        } else {
            print("⏳ Cloud sync skipped due to lockout timer.")
        }
    }
    
    @MainActor // Ensure UI/state updates are on main thread
    func updateEntry(entry: WritingEntry, newContent: String) async throws -> Bool {
        guard entry.isEditable else { return false }
        
        let wordCount = newContent.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
        if wordCount > 1000 { return false }
        
        let updatedEntry = entry
        updatedEntry.content = newContent
        
        // Uses self.entryStore
        entryStore.updateEntry(updatedEntry)
        
        let loaded = await Task.detached { await self.entryStore.entries.sorted { $0.date > $1.date } }.value
        await MainActor.run { self.entries = loaded }
        
        if useCloudSync && shouldSyncToCloud() {
            try await cloudKitManager.updateEntry(updatedEntry)
            markCloudSynced()
            print("✅ Synced to CloudKit (with lockout)")
        } else {
            print("⏳ Cloud sync skipped due to lockout timer.")
        }
        return true
    }
    
    @MainActor // Ensure UI/state updates are on main thread
    func toggleFavorite(for entry: WritingEntry) async throws {
        let updatedEntry = entry
        updatedEntry.isFavorite.toggle()
        
        // Uses self.entryStore
        entryStore.updateEntry(updatedEntry)
        
        let loaded = await Task.detached { await self.entryStore.entries.sorted { $0.date > $1.date } }.value
        await MainActor.run { self.entries = loaded }
        
        if useCloudSync && shouldSyncToCloud() {
            try await cloudKitManager.updateEntry(updatedEntry)
            markCloudSynced()
            print("✅ Synced to CloudKit (with lockout)")
        } else {
            print("⏳ Cloud sync skipped due to lockout timer.")
        }
    }
    
    @MainActor // Ensure UI/state updates are on main thread
    func deleteEntry(_ entry: WritingEntry) async throws {
        // Add await back as entryStore.deleteEntry is async
        await entryStore.deleteEntry(entry) // Added await back
        
        let loaded = await Task.detached { await self.entryStore.entries.sorted { $0.date > $1.date } }.value
        await MainActor.run { self.entries = loaded }
        
        UserDefaults.standard.set(entry.date, forKey: "lastDeletedEntryDate")
        
        if useCloudSync && shouldSyncToCloud() {
            try await cloudKitManager.deleteEntry(entry)
            markCloudSynced()
            print("✅ Synced to CloudKit (with lockout)")
        } else {
            print("⏳ Cloud sync skipped due to lockout timer.")
        }
    }
    
    // MARK: - Helper Functions
    
    func addEntryWithCustomDate(prompt: String, content: String, date: Date, isFavorite: Bool = false, mode: String = "dailyHabit") async throws {
        let writingMode = WritingEntry.WritingMode(rawValue: mode) ?? .dailyHabit
        let entry = WritingEntry(
            date: date,
            prompt: prompt,
            content: content,
            isFavorite: isFavorite,
            writingMode: writingMode
        )
        try await addEntry(entry)
    }
    
    // Mark function as async and add await to the async call
    func clearEntries() async { 
        // Call entryStore.clearEntries asynchronously
        await entryStore.clearEntries()
        // Update local state (this part is synchronous)
        entries = [] 
    }
    
    // Method to refresh entries from the entry store
    func refreshEntries() async throws {
        entries = entryStore.entries
        try await resetForNewDay()
    }
    
    private func resetForNewDay() async throws {
        try await loadPrompt()
    }
    
    // MARK: - Helper Functions
    
    @MainActor // Ensure UI/state updates are on main thread
    func saveEntry(prompt: String, content: String) async throws -> Bool {
        // Content validation
        let wordCount = content.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
        
        if writingMode == .dailyHabit && wordCount < minimumWordCountValue {
            return false // Reject if below minimum word count for daily habit
        }
        
        if writingMode == .storyteller && wordCount > 1000 {
            return false // Reject if above maximum for storyteller mode
        }
        
        // Create the entry
        let entry = WritingEntry(
            date: Date(),
            prompt: prompt,
            content: content,
            isFavorite: false,
            writingMode: writingMode
        )
        
        // Calls self.addEntry (already @MainActor)
        try await addEntry(entry)
        
        if writingMode == .dailyHabit {
            // Uses self.habitsManager - Assume async, adding back 'try' as it might throw
            try await habitsManager.recordWritingForToday() // Added try back
            
            // Uses self.notificationManager - assume clearBadgeCount is sync
            notificationManager.clearBadgeCount()
            
            // Uses self.achievementsManager - Assume async, adding back 'try' as it might throw
            await achievementsManager.checkForAchievements(at: entry.date) // Added try back
            
            // Calls self.resetForNewDay - Keep await, assume it's async throws
            try await resetForNewDay()
        }
        
        return true
    }
    
    func getDailyHabitEntries() async -> [WritingEntry] {
        // Add await as entryStore.getDailyHabitEntries is async
        return await entryStore.getDailyHabitEntries() // Added await
    }
    
    func getStorytellerEntries() async -> [WritingEntry] {
        // Add await as entryStore.getStorytellerEntries is async
        return await entryStore.getStorytellerEntries() // Added await
    }
    
    private func getCurrentDate() -> Date {
        return UserDefaults.standard.object(forKey: "debugDateOverride") as? Date ?? Date()
    }
    
    // Function to check if there's an entry for today in Daily Habit mode
    func hasDailyHabitEntryForToday() -> Bool {
        let calendar = Calendar.current
        let today = Date()
        
        return entries.contains { entry in
            calendar.isDate(entry.date, inSameDayAs: today) && entry.writingMode == .dailyHabit
        }
    }
    
    // Rename this entry saving method and remove cache logic
    func cacheAndSyncEntry(_ entry: WritingEntry) async throws {
        entryStore.saveEntry(entry) // Save to persistent store
        // entryCache.setObject(entry, forKey: entry.id.uuidString as NSString) // Remove cache set
        
        await MainActor.run { // Ensure UI updates happen on main thread
            if let index = entries.firstIndex(where: { $0.id == entry.id }) {
                entries[index] = entry
            } else {
                // Only append if not already present to avoid duplicates if called unexpectedly
                if !entries.contains(where: { $0.id == entry.id }) {
                     entries.append(entry)
                     // Sort entries after appending a new one if needed
                     entries.sort { $0.date > $1.date }
                }
            }
        }
        
        if useCloudSync {
            try await cloudKitManager.saveEntry(entry)
        }
    }
    
    func getCurrentPrompt() -> String {
        return currentPrompt
    }
    
    // backupToCloud is nonisolated - needs explicit await for manager access
    nonisolated func backupToCloud() async {
        // Switch to main actor for UI updates
        await MainActor.run { isBackingUp = true }
        let entriesToBackup = await MainActor.run { self.entries } // Get entries on main actor

        let ckManager = CloudKitManager.shared // Await access to shared instance
        var backupCount = 0
        for entry in entriesToBackup {
            do {
                try await ckManager.updateEntry(entry) // Use awaited instance
                print("Backed up entry: \(entry.id) - Favorite status: \(entry.isFavorite)")
                backupCount += 1
            } catch {
                print("Error backing up entry \(entry.id): \(error.localizedDescription)")
                // Optionally handle individual entry backup errors
            }
        }

        let finalCount = backupCount
        await MainActor.run {
            backupSuccessMessage = "Successfully backed up \(finalCount) entries to iCloud."
            showBackupSuccess = true
            isBackingUp = false
        }
    }

    // restoreFromCloud is nonisolated - needs explicit await for manager access
    nonisolated func restoreFromCloud() async {
        // Switch to main actor for UI updates
        await MainActor.run { isRestoring = true }
        
        let ckManager = CloudKitManager.shared // Await access to shared instance
        do {
            let restoredEntries = try await ckManager.forceRestoreFromCloud() // Use awaited instance

            // Process entries to ensure all properties are preserved
            for entry in restoredEntries {
                print("Restored entry: \(entry.id) - Favorite status: \(entry.isFavorite)")
            }

            await MainActor.run {
                // Update the main entries list
                self.entries = restoredEntries.sorted { $0.date > $1.date } // Ensure sorting

                // Also update the local store to ensure persistence
                self.entryStore.setEntries(restoredEntries) // Use the new setEntries method

                isRestoring = false
            }
        } catch {
            await MainActor.run {
                restoreErrorMessage = error.localizedDescription
                showRestoreError = true
                isRestoring = false
            }
        }
    }

    // Add this method if you still need the warning logic
    func handleCloudSyncToggleChange(newValue: Bool) {
        if !newValue {
            // Logic to potentially show a warning before disabling
             showCloudWarning = true // Trigger the alert via @Published property
        } else {
            // Enabling sync, potentially trigger an initial sync if needed
            Task {
                 try? await syncWithCloud()
            }
        }
    }
}
