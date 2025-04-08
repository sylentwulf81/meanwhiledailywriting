import Foundation
import SwiftUI
import Combine

@MainActor
class WritingViewModel: ObservableObject {
    @Published var editingEntry: WritingEntry?
    @Published var currentPrompt: String = ""
    @Published private(set) var isCurrentPromptAIGenerated: Bool = false
    @Published var selectedGenre: PromptGenre = .basic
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
    private let promptManager: PromptManager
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
    
    private var entriesLoadTask: Task<Void, Error>?
    
    // Add published properties for UI feedback
    @Published var isBackingUp: Bool = false
    @Published var isRestoring: Bool = false
    @Published var showBackupSuccess: Bool = false
    @Published var showRestoreError: Bool = false
    @Published var backupSuccessMessage: String = ""
    @Published var restoreErrorMessage: String = ""
    @Published var showCloudWarning: Bool = false // Add this if needed for the warning alert
    
    // Initializer now explicitly takes dependencies
    // Added default values for easier instantiation where singletons are desired
    init(promptManager: PromptManager = .shared, 
         entryStore: EntryStore = .shared,
         cloudKitManager: CloudKitManager = .shared,
         habitsManager: HabitsManager = .shared,
         achievementsManager: AchievementsManager = .shared,
         notificationManager: NotificationManager = .shared) {
        
        // Store injected dependencies
        self.promptManager = promptManager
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
            // Load initial prompt - uses self.promptManager
            do {
                try await self.loadPrompt()
            } catch {
                print("Initial prompt load error: \(error.localizedDescription)")
            }
            
            // Initial cloud sync - uses self.cloudKitManager
            if self.useCloudSync {
                do {
                    try await self.syncWithCloud()
                } catch {
                    print("Initial sync error: \(error.localizedDescription)")
                }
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
        
        // Check cached value
        return UserDefaults.standard.bool(forKey: "hasDailyHabitEntryForToday") || hasDailyHabitEntryForToday()
    }
    
    func changeGenre(_ genre: PromptGenre) {
        selectedGenre = genre
        Task {
            try? await loadPrompt()
        }
    }
    
    @discardableResult
    @MainActor
    func changeGenreAndWait(_ genre: PromptGenre) async throws -> String {
        selectedGenre = genre
        let (prompt, isAI) = try await promptManager.getPromptWithSource(for: genre)
        currentPrompt = prompt
        isCurrentPromptAIGenerated = isAI
        return prompt
    }
    
    func getPromptForGenre(_ genre: PromptGenre) -> String {
        // Return the current prompt or a default value for the genre
        switch genre {
        case .basic:
            return currentPrompt.isEmpty ? "Write about your thoughts, feelings, or experiences today." : currentPrompt
        case .mystery:
            return currentPrompt.isEmpty ? "Write a mystery story with an unexpected twist." : currentPrompt
        case .sciFi:
            return currentPrompt.isEmpty ? "Create a story set in a futuristic world with advanced technology." : currentPrompt
        case .fantasy:
            return currentPrompt.isEmpty ? "Write a fantasy tale with magical elements and creatures." : currentPrompt
        case .romance:
            return currentPrompt.isEmpty ? "Create a story about two characters meeting and developing a connection." : currentPrompt
        case .horror:
            return currentPrompt.isEmpty ? "Write a suspenseful horror story that creates a sense of dread." : currentPrompt
        case .dreamy:
            return currentPrompt.isEmpty ? "Create a surreal, dreamlike scenario that blurs the line between reality and imagination." : currentPrompt
        }
    }
    
    private func loadPrompt() async throws {
        currentPrompt = await promptManager.getPrompt(for: selectedGenre)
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
            
            // Create a dictionary of entries by ID for easier lookup
            var entryDict = [UUID: WritingEntry]()
            
            // First add all local entries to the dictionary
            for entry in entries {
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
                    let entryToUpdate = cloudEntry // Create mutable copy
                    if existingEntry.isFavorite != entryToUpdate.isFavorite {
                        entryToUpdate.isFavorite = existingEntry.isFavorite // Update the copy

                        // Update the cloud with local favorite status
                        Task {
                            try? await cloudKitManager.updateEntry(entryToUpdate)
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
            
            // Convert the dictionary back to array and sort
            await MainActor.run {
                entries = Array(entryDict.values).sorted { $0.date > $1.date }
            }
            
            // Save to local store while avoiding duplicates
            for entry in entries {
                entryStore.updateEntry(entry)
            }
            
            // Upload any new local entries that don't exist in the cloud
            var uploadedEntries = 0
            for entry in entries {
                if !cloudEntries.contains(where: { $0.id == entry.id }) {
                    do {
                        try await cloudKitManager.updateEntry(entry) // Use updateEntry instead of saveEntry
                        uploadedEntries += 1
                    } catch {
                        print("❌ Error saving entry to cloud: \(error.localizedDescription)")
                        continue
                    }
                }
            }
            
            print("📱 Sync complete - Updated: \(updatedEntries), Added: \(addedEntries), Uploaded: \(uploadedEntries)")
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

        // 3. Sync to CloudKit (background)
        if useCloudSync {
            Task { // CloudKit sync in background
                do {
                    // Uses self.cloudKitManager
                    try await cloudKitManager.saveEntry(entry)
                    print("✅ Successfully saved entry to CloudKit from ViewModel: \(entry.id)")
                } catch {
                    print("❌ Error saving entry to CloudKit from ViewModel: \(error.localizedDescription)")
                }
            }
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
        entries = entryStore.entries // Reload entries after update
        
        if useCloudSync {
            // Uses self.cloudKitManager
            try await cloudKitManager.updateEntry(updatedEntry)
        }
        return true
    }
    
    @MainActor // Ensure UI/state updates are on main thread
    func toggleFavorite(for entry: WritingEntry) async throws {
        let updatedEntry = entry
        updatedEntry.isFavorite.toggle()
        
        // Uses self.entryStore
        entryStore.updateEntry(updatedEntry)
        entries = entryStore.entries // Reload entries after toggle
        
        if useCloudSync {
            // Uses self.cloudKitManager
            try await cloudKitManager.updateEntry(updatedEntry)
        }
    }
    
    @MainActor // Ensure UI/state updates are on main thread
    func deleteEntry(_ entry: WritingEntry) async throws {
        // Add await back as entryStore.deleteEntry is async
        await entryStore.deleteEntry(entry) // Added await back
        entries = entryStore.entries // Reload entries after delete
        UserDefaults.standard.set(entry.date, forKey: "lastDeletedEntryDate")
        
        if useCloudSync {
            // Uses self.cloudKitManager
            try await cloudKitManager.deleteEntry(entry)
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
        return getPromptForGenre(selectedGenre)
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
