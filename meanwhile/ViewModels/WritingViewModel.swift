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
    
    @WritingModeStorage("writingMode") var writingMode: WritingEntry.WritingMode = .dailyHabit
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
    
    private let cloudKitManager = CloudKitManager.shared
    private let promptManager: PromptManager
    nonisolated private let entryStore: EntryStore
    private let calendar = Calendar.current
    
    // Nonisolated accessor methods for properties needed in nonisolated contexts
    nonisolated private var nonisolatedUseCloudStorage: Bool {
        return UserDefaults.standard.bool(forKey: "useCloudStorage")
    }
    
    // Preview mode accessor removed
    
    // Add a cache size limit
    private let maxCacheSize = 100
    private var entryCache: NSCache<NSString, WritingEntry> = {
        let cache = NSCache<NSString, WritingEntry>()
        cache.countLimit = 100
        return cache
    }()
    
    private var entriesLoadTask: Task<Void, Error>?
    
    // Add published properties for UI feedback
    @Published var isBackingUp: Bool = false
    @Published var isRestoring: Bool = false
    @Published var showBackupSuccess: Bool = false
    @Published var showRestoreError: Bool = false
    @Published var backupSuccessMessage: String = ""
    @Published var restoreErrorMessage: String = ""
    @Published var showCloudWarning: Bool = false // Add this if needed for the warning alert
    
    nonisolated init(promptManager: PromptManager = .shared, entryStore: EntryStore = .shared) {
        self.promptManager = promptManager
        self.entryStore = entryStore
        
        // Setup background cleanup and notifications from nonisolated context
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(cleanupCache),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDataReset),
            name: Notification.Name("AppDataReset"),
            object: nil
        )
        
        // Initialize UI state on main actor
        Task { @MainActor in
            self.entries = entryStore.entries
            
            // Load initial prompt
            try? await self.loadPrompt()
            
            // Initial cloud sync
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
    
    @objc private func cleanupCache() {
        entryCache.removeAllObjects()
    }
    
    // Optimize entry loading
    func loadEntries() async throws {
        // Cancel any existing load task
        entriesLoadTask?.cancel()
        
        // Create new load task
        entriesLoadTask = Task<Void, Error> {
            // Load entries in batches of 20
            let batchSize = 20
            var loadedEntries: [WritingEntry] = []
            
            for batch in stride(from: 0, to: entryStore.entries.count, by: batchSize) {
                let end = min(batch + batchSize, entryStore.entries.count)
                let batchEntries = Array(entryStore.entries[batch..<end])
                loadedEntries.append(contentsOf: batchEntries)
                
                // Update UI with each batch
                await MainActor.run {
                    entries = loadedEntries
                }
                
                // Check for cancellation
                if Task.isCancelled { return }
                
                // Brief pause between batches to allow UI updates
                try await Task.sleep(nanoseconds: 10_000_000) // 10ms
            }
        }
        
        // Wait for the task to complete
        try await entriesLoadTask?.value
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
        currentPrompt = try await promptManager.getPrompt(for: selectedGenre)
    }
    
    @objc private func handleAppDataReset() {
        Task { @MainActor in
            do {
                try await clearEntries()
            } catch {
                print("Error in reset: \(error)")
            }
        }
    }
    
    // MARK: - Cloud Sync
    
    func syncWithCloud() async throws {
        // Double-check preview mode status before any cloud operations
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
                    var entryToUpdate = cloudEntry // Create mutable copy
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
    
    func addEntry(_ entry: WritingEntry) async throws {
        entryStore.saveEntry(entry)
        entries = entryStore.entries

        // Double-check preview mode status before any cloud operations
        if useCloudSync {
            // Wrap the async CloudKit call in a Task and handle errors
            Task {
                do {
                    try await cloudKitManager.saveEntry(entry)
                    print("✅ Successfully saved entry to CloudKit from ViewModel: \\(entry.id)")
                } catch {
                    // Log error if CloudKit save fails
                    print("❌ Error saving entry to CloudKit from ViewModel: \\(error.localizedDescription)")
                }
            }
        }
    }
    
    func updateEntry(entry: WritingEntry, newContent: String) async throws -> Bool {
        guard entry.isEditable else { return false }
        
        let wordCount = newContent.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
        if wordCount > 1000 { return false }
        
        let updatedEntry = entry
        updatedEntry.content = newContent
        
        entryStore.updateEntry(updatedEntry)
        entries = entryStore.entries
        
        // Double-check preview mode status before any cloud operations
        if useCloudSync {
            try await cloudKitManager.updateEntry(updatedEntry)
        }
        return true
    }
    
    func toggleFavorite(for entry: WritingEntry) async throws {
        let updatedEntry = entry
        updatedEntry.isFavorite.toggle()
        
        entryStore.updateEntry(updatedEntry)
        entries = entryStore.entries
        
        // Double-check preview mode status before any cloud operations
        if useCloudSync {
            try await cloudKitManager.updateEntry(updatedEntry)
        }
    }
    
    func deleteEntry(_ entry: WritingEntry) async throws {
        await entryStore.deleteEntry(entry)
        entries = entryStore.entries
        UserDefaults.standard.set(entry.date, forKey: "lastDeletedEntryDate")
        
        // Double-check preview mode status before any cloud operations
        if useCloudSync {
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
    
    func clearEntries() async throws {
        try await entryStore.clearEntries()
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
        
        // Call addEntry to handle saving locally, updating UI state, and CloudKit sync
        try await addEntry(entry)
        
        // Record the streak when an entry is saved (only for dailyHabit mode)
        if writingMode == .dailyHabit {
            try await HabitsManager.shared.recordWritingForToday()
            
            // Clear notifications since user has written for the day
            NotificationManager.shared.clearBadgeCount()
            
            // Check for achievements
            try await AchievementsManager.shared.checkForAchievements(at: entry.date)
            
            // Reset for new day after saving
            try await resetForNewDay()
        }
        
        // Removed direct CloudKit save and secondary entries update from here
        
        return true
    }
    
    func getDailyHabitEntries() async -> [WritingEntry] {
        await entryStore.getDailyHabitEntries()
    }
    
    func getStorytellerEntries() async -> [WritingEntry] {
        await entryStore.getStorytellerEntries()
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
    
    // Optimize entry saving
    func saveEntry(_ entry: WritingEntry) async throws {
        entryStore.saveEntry(entry)
        entryCache.setObject(entry, forKey: entry.id.uuidString as NSString)
        
        await MainActor.run {
            if let index = entries.firstIndex(where: { $0.id == entry.id }) {
                entries[index] = entry
            } else {
                entries.append(entry)
            }
        }
        
        if useCloudSync {
            try await cloudKitManager.saveEntry(entry)
        }
    }
    
    func getCurrentPrompt() -> String {
        return getPromptForGenre(selectedGenre)
    }
    
    nonisolated func backupToCloud() async {
        await MainActor.run {
            isBackingUp = true
        }

        // Get current entries (ensure this is done safely)
        let entriesToBackup = await MainActor.run { self.entries }

        // Upload each entry to ensure they're all synced
        var backupCount = 0
        for entry in entriesToBackup {
            do {
                try await CloudKitManager.shared.updateEntry(entry)
                print("Backed up entry: \\(entry.id) - Favorite status: \\(entry.isFavorite)")
                backupCount += 1
            } catch {
                print("Error backing up entry \\(entry.id): \\(error.localizedDescription)")
                // Optionally handle individual entry backup errors
            }
        }

        let finalCount = backupCount
        await MainActor.run {
            backupSuccessMessage = "Successfully backed up \\(finalCount) entries to iCloud."
            showBackupSuccess = true
            isBackingUp = false
        }
    }

    nonisolated func restoreFromCloud() async {
        await MainActor.run {
            isRestoring = true
        }

        do {
            let restoredEntries = try await CloudKitManager.shared.forceRestoreFromCloud()

            // Process entries to ensure all properties are preserved
            for entry in restoredEntries {
                print("Restored entry: \\(entry.id) - Favorite status: \\(entry.isFavorite)")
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

    // MARK: - Cache Management
    
    // Public method to clear the entry cache
    func resetEntryCache() {
        entryCache.removeAllObjects()
        print("🗑️ Cleared entry cache")
    }
}
