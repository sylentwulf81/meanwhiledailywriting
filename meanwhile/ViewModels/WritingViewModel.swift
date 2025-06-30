// Ensure PromptGenre.swift is included in your target! If you see "Cannot find type 'PromptGenre' in scope", check that 'PromptGenre.swift' is part of your app target (File Inspector > Target Membership). No explicit import is necessary if it's in the same module.

import Foundation
import SwiftUI
import Combine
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
    @AppStorage("enableSeedContent") private var _enableSeedContent: Bool = false
    
    // Store original user entries when demo mode is enabled
    @AppStorage("originalUserEntries") private var originalUserEntriesData: Data = Data()
    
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
    
    // Public accessor for seed content
    public var enableSeedContent: Bool {
        get { _enableSeedContent }
        set { 
            if newValue != _enableSeedContent {
                if newValue {
                    // Enabling demo mode - save current user data
                    saveOriginalUserData()
                } else {
                    // Disabling demo mode - restore original user data
                    restoreOriginalUserData()
                }
                _enableSeedContent = newValue
            }
        }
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
        
        // Initial data loading - EntryStore now loads local data in init()
        self.entries = entryStore.entries // This will now contain local data immediately
        
        Task {
            // Load initial prompt
            do {
                try await self.loadPrompt()
            } catch {
                print("Initial prompt load error: \(error.localizedDescription)")
            }
            
            // Check if cloud sync is needed (only if we have local data and cloud is enabled)
            if useCloudSync && !entries.isEmpty {
                print("📱 Local data found (\(entries.count) entries), checking if cloud sync is needed...")
                // Only sync if we have local data and cloud is enabled
                // This prevents unnecessary iCloud calls on fresh installs
            } else if useCloudSync && entries.isEmpty {
                print("📱 No local data found, will check iCloud for existing entries...")
                // Only check iCloud if we have no local data
                await checkForCloudData()
            } else {
                print("📱 Cloud sync disabled or no local data, skipping iCloud operations")
            }
            
            // Check if seed content should be generated (only if no entries exist)
            if _enableSeedContent && entries.isEmpty {
                print("🌱 Seed content enabled and no entries found, generating demo content...")
                await generateSeedContent()
            }
            
            // If demo mode is enabled but we have entries, replace them with demo content
            if _enableSeedContent && !entries.isEmpty {
                print("🌱 Demo mode enabled with existing entries, replacing with demo content...")
                await generateSeedContent()
            }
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
        
        // Always check the current date instead of relying on cached value
        return hasDailyHabitEntryForToday()
    }
    
    private func loadPrompt() async throws {
        // Only load if we don't have a current prompt
        if currentPrompt.isEmpty {
            currentPrompt = "This is a generic placeholder prompt."
            isCurrentPromptAIGenerated = true // All prompts are now AI-generated
        }
    }
    
    // MARK: - Cloud Sync
    
    /// Checks for cloud data only when local storage is empty
    private func checkForCloudData() async {
        guard useCloudSync && entries.isEmpty else {
            print("📱 Skipping cloud data check - local data exists or cloud sync disabled")
            return
        }
        
        do {
            print("📱 No local data found, checking iCloud for existing entries...")
            let cloudEntries = try await cloudKitManager.fetchEntries()
            
            if !cloudEntries.isEmpty {
                print("📱 Found \(cloudEntries.count) entries in iCloud, restoring to local storage")
                await MainActor.run {
                    self.entries = cloudEntries.sorted { $0.date > $1.date }
                }
                
                // Save to local store
                for entry in cloudEntries {
                    entryStore.updateEntry(entry)
                }
                
                print("✅ Successfully restored \(cloudEntries.count) entries from iCloud")
            } else {
                print("📱 No entries found in iCloud, starting with empty local storage")
            }
        } catch {
            print("❌ Error checking iCloud data: \(error.localizedDescription)")
            // Don't throw here - we want the app to work even if iCloud is unavailable
        }
    }
    
    func syncWithCloud() async throws {
        guard useCloudSync else {
            print("ℹ️ Cloud sync skipped - cloud storage disabled")
            return
        }
        
        // Check if we have local data first
        if entries.isEmpty {
            print("📱 No local data to sync, checking iCloud for existing entries...")
            await checkForCloudData()
            return
        }
        
        do {
            print("📱 Starting cloud sync with \(entries.count) local entries...")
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
    
    // Generate seed content for demo purposes
    func generateSeedContent() async {
        // Clear existing entries first
        await clearEntries()
        
        // Create entries from sample data
        for sampleEntry in SampleData.entries {
            let date = Calendar.current.date(byAdding: .day, value: -sampleEntry.daysAgo, to: Date()) ?? Date()
            
            let entry = WritingEntry(
                date: date,
                prompt: sampleEntry.prompt,
                content: sampleEntry.content,
                isFavorite: sampleEntry.isFavorite,
                writingMode: sampleEntry.writingMode,
                genre1: sampleEntry.genre,
            )
            
            try? await addEntry(entry)
        }
        
        print("✅ Generated \(SampleData.entries.count) seed entries for demo")
    }
    
    // Save original user data before enabling demo mode
    private func saveOriginalUserData() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(entries)
            originalUserEntriesData = data
            print("💾 Saved \(entries.count) original user entries")
        } catch {
            print("❌ Failed to save original user data: \(error.localizedDescription)")
        }
    }
    
    // Restore original user data when disabling demo mode
    private func restoreOriginalUserData() {
        guard !originalUserEntriesData.isEmpty else {
            print("ℹ️ No original user data to restore")
            return
        }
        
        do {
            let decoder = JSONDecoder()
            let originalEntries = try decoder.decode([WritingEntry].self, from: originalUserEntriesData)
            
            Task { @MainActor in
                // Clear current entries (demo content)
                await clearEntries()
                
                // Restore original entries
                for entry in originalEntries {
                    try? await addEntry(entry)
                }
                
                print("✅ Restored \(originalEntries.count) original user entries")
            }
        } catch {
            print("❌ Failed to restore original user data: \(error.localizedDescription)")
        }
    }
    
    // Method to refresh entries from the entry store
    func refreshEntries() async throws {
        entries = entryStore.entries
        try await resetForNewDay()
    }
    
    private func resetForNewDay() async throws {
        // Clear the daily habit cache to ensure it's recalculated for the new day
        UserDefaults.standard.removeObject(forKey: "hasDailyHabitEntryForToday")
        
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
    
    // Method to refresh the daily habit status and clear cache
    func refreshDailyHabitStatus() {
        // Clear the cache to force recalculation
        UserDefaults.standard.removeObject(forKey: "hasDailyHabitEntryForToday")
        
        // Trigger UI update by accessing the computed property
        objectWillChange.send()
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
    
    // MARK: - Manual Cloud Operations
    
    /// Manual sync method that users can trigger explicitly
    func manualSyncWithCloud() async throws {
        print("📱 Manual cloud sync triggered by user")
        try await syncWithCloud()
    }
    
    /// Backup current entries to iCloud
    func backupToCloud() async {
        guard useCloudSync else {
            print("ℹ️ Cloud backup skipped - cloud storage disabled")
            return
        }
        
        await MainActor.run {
            isBackingUp = true
        }
        
        do {
            print("📱 Starting manual backup to iCloud...")
            var backupCount = 0
            
            for entry in entries {
                try await cloudKitManager.updateEntry(entry)
                backupCount += 1
            }
            
            await MainActor.run {
                backupSuccessMessage = "Successfully backed up \(backupCount) entries to iCloud."
                showBackupSuccess = true
                isBackingUp = false
            }
            
            print("✅ Manual backup completed: \(backupCount) entries")
        } catch {
            print("❌ Manual backup failed: \(error.localizedDescription)")
            await MainActor.run {
                restoreErrorMessage = error.localizedDescription
                showRestoreError = true
                isRestoring = false
            }
        }
    }
    
    /// Restore entries from iCloud
    func restoreFromCloud() async {
        guard useCloudSync else {
            print("ℹ️ Cloud restore skipped - cloud storage disabled")
            return
        }
        
        await MainActor.run {
            isRestoring = true
        }
        
        do {
            print("📱 Starting manual restore from iCloud...")
            let cloudEntries = try await cloudKitManager.fetchEntries()
            
            await MainActor.run {
                entries = cloudEntries.sorted { $0.date > $1.date }
                
                // Update local store
                for entry in cloudEntries {
                    entryStore.updateEntry(entry)
                }
                
                isRestoring = false
            }
            
            print("✅ Manual restore completed: \(cloudEntries.count) entries")
        } catch {
            print("❌ Manual restore failed: \(error.localizedDescription)")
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
    
    // MARK: - Prompt Management
    
    /// Regenerate all prompts for today using the PromptManager
    func regenerateAllPromptsForToday() async {
        promptManager.regeneratePromptsForToday()
        
        // Sync the updated prompt cache to iCloud
        await promptManager.syncPromptCacheToCloud()
        
        print("✅ All prompts for today have been regenerated and synced to iCloud")
    }
}
