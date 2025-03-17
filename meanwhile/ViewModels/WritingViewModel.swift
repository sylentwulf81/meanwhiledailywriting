import Foundation
import SwiftUI
import Combine

@MainActor
class WritingViewModel: ObservableObject {
    @Published var entries: [WritingEntry] = []
    @Published var editingEntry: WritingEntry?
    @Published var currentPrompt: String = ""
    @Published var selectedGenre: PromptGenre = .basic
    
    @WritingModeStorage("writingMode") var writingMode: WritingEntry.WritingMode = .dailyHabit
    @AppStorage("minimumWordCountValue") var minimumWordCountValue: Int = 100
    @AppStorage("useCloudStorage") private var useCloudStorage: Bool = true
    @AppStorage("isPreviewMode") private var isPreviewMode: Bool = false
    @AppStorage("disableWritingLockout") private var disableWritingLockout: Bool = false
    
    private let cloudKitManager = CloudKitManager.shared
    private let promptManager = PromptManager.shared
    nonisolated private let entryStore: EntryStore
    private let calendar = Calendar.current
    
    // Nonisolated accessor methods for properties needed in nonisolated contexts
    nonisolated private var nonisolatedUseCloudStorage: Bool {
        return UserDefaults.standard.bool(forKey: "useCloudStorage")
    }
    
    nonisolated private var nonisolatedIsPreviewMode: Bool {
        return UserDefaults.standard.bool(forKey: "isPreviewMode")
    }
    
    init(entryStore: EntryStore = .shared) {
        self.entryStore = entryStore
        self.entries = entryStore.entries
        
        // Load initial prompt
        Task {
            await loadPrompt()
            // Initial cloud sync
            if useCloudStorage {
                do {
                    try await syncWithCloud()
                } catch {
                    print("Initial sync error: \(error.localizedDescription)")
                }
            }
        }
        
        // Listen for app data reset notification
        NotificationCenter.default.addObserver(self, selector: #selector(handleAppDataReset), name: Notification.Name("AppDataReset"), object: nil)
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
            await loadPrompt()
        }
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
        case .lynchian:
            return currentPrompt.isEmpty ? "Create a surreal, dreamlike scenario that blurs the line between reality and imagination." : currentPrompt
        }
    }
    
    private func loadPrompt() async {
        currentPrompt = await promptManager.getPrompt(for: selectedGenre)
    }
    
    @objc private func handleAppDataReset() {
        Task {
            do {
                // Make it explicit that we're waiting for an async operation
                try await Task.sleep(nanoseconds: 0) // No-op sleep to satisfy compiler
                await clearEntries()
            } catch {
                print("Error in reset: \(error)")
            }
        }
    }
    
    // MARK: - Cloud Sync
    
    func syncWithCloud() async throws {
        // Double-check preview mode status before any cloud operations
        guard useCloudStorage && !isPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") else { 
            print("📱 Cloud sync skipped: useCloudStorage=\(useCloudStorage), isPreviewMode=\(isPreviewMode)")
            return 
        }
        
        do {
            print("📱 Starting cloud sync...")
            let cloudEntries = try await cloudKitManager.fetchEntries()
            print("📱 Fetched \(cloudEntries.count) entries from cloud")
            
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
                    // If entry exists locally and in cloud, preserve local favorite status if different
                    if existingEntry.isFavorite != cloudEntry.isFavorite {
                        print("Favorite status differs for entry \(cloudEntry.id): Local: \(existingEntry.isFavorite), Cloud: \(cloudEntry.isFavorite)")
                        // Preserve local favorite status and update cloud
                        cloudEntry.isFavorite = existingEntry.isFavorite
                        
                        // Update the cloud with local favorite status
                        Task {
                            try? await cloudKitManager.updateEntry(cloudEntry)
                        }
                    }
                    updatedEntries += 1
                } else {
                    addedEntries += 1
                }
                
                // Add or update the entry in our dictionary
                entryDict[cloudEntry.id] = cloudEntry
            }
            
            // Convert the dictionary back to array and sort
            entries = Array(entryDict.values).sorted { $0.date > $1.date }
            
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
                        print("Error saving entry to cloud: \(error)")
                        continue
                    }
                }
            }
            
            print("📱 Sync complete - Updated: \(updatedEntries), Added: \(addedEntries), Uploaded: \(uploadedEntries)")
        } catch {
            print("❌ Error syncing with cloud: \(error)")
            entries = entryStore.entries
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
    
    func addEntry(_ entry: WritingEntry) {
        entryStore.saveEntry(entry)
        entries = entryStore.entries
        
        // Double-check preview mode status before any cloud operations
        if useCloudStorage && !isPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") {
            Task {
                try? await cloudKitManager.saveEntry(entry)
            }
        }
    }
    
    func updateEntry(entry: WritingEntry, newContent: String) async -> Bool {
        guard entry.isEditable else { return false }
        
        let wordCount = newContent.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
        if wordCount > 1000 { return false }
        
        let updatedEntry = entry
        updatedEntry.content = newContent
        
        entryStore.updateEntry(updatedEntry)
        entries = entryStore.entries
        
        // Double-check preview mode status before any cloud operations
        if useCloudStorage && !isPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") {
            try? await cloudKitManager.updateEntry(updatedEntry)
        }
        return true
    }
    
    func toggleFavorite(for entry: WritingEntry) async {
        let updatedEntry = entry
        updatedEntry.isFavorite.toggle()
        
        await entryStore.updateEntry(updatedEntry)
        entries = entryStore.entries
        
        // Double-check preview mode status before any cloud operations
        if useCloudStorage && !isPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") {
            try? await cloudKitManager.updateEntry(updatedEntry)
        }
    }
    
    func deleteEntry(_ entry: WritingEntry) async {
        await entryStore.deleteEntry(entry)
        entries = entryStore.entries
        UserDefaults.standard.set(entry.date, forKey: "lastDeletedEntryDate")
        
        // Double-check preview mode status before any cloud operations
        if useCloudStorage && !isPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") {
            try? await cloudKitManager.deleteEntry(entry)
        }
    }
    
    // MARK: - Preview Mode Functions
    
    func addEntryWithCustomDate(prompt: String, content: String, date: Date, isFavorite: Bool = false, mode: String = "dailyHabit") async {
        let writingMode = WritingEntry.WritingMode(rawValue: mode) ?? .dailyHabit
        let entry = WritingEntry(
            date: date,
            prompt: prompt,
            content: content,
            isFavorite: isFavorite,
            writingMode: writingMode
        )
        entryStore.saveEntry(entry)
        entries = entryStore.entries
    }
    
    func clearEntries() async {
        await entryStore.clearEntries()
        entries = []
    }
    
    // Method to refresh entries from the entry store
    func refreshEntries() {
        entries = entryStore.entries
    }
    
    private func resetForNewDay() {
        Task {
            await loadPrompt()
        }
    }
    
    // MARK: - Helper Functions
    
    func saveEntry(prompt: String, content: String) async -> Bool {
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
        
        entryStore.saveEntry(entry)
        entries = entryStore.entries
        
        // Record the streak when an entry is saved (only for dailyHabit mode)
        if writingMode == .dailyHabit {
            HabitsManager.shared.recordWritingForToday()
            
            // Clear notifications since user has written for the day
            NotificationManager.shared.clearBadgeCount()
            
            // Check for achievements
            AchievementsManager.shared.checkForAchievements(at: entry.date)
        }
        
        // Double-check preview mode status before any cloud operations
        if useCloudStorage && !isPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") {
            try? await cloudKitManager.saveEntry(entry)
        }
        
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
    
    nonisolated func saveEntry(_ entry: WritingEntry) {
        // Use nonisolated accessor to get CloudKitManager shared instance
        let cloudKitManager = CloudKitManager.nonisolatedShared
        entryStore.saveEntry(entry)
        
        Task { @MainActor in
            entries = entryStore.entries
            
            // Double-check preview mode status before any cloud operations
            if nonisolatedUseCloudStorage && !nonisolatedIsPreviewMode && !UserDefaults.standard.bool(forKey: "isPreviewModeEnabled") {
                do {
                    try await cloudKitManager.saveEntry(entry)
                } catch {
                    print("Error saving entry to cloud: \(error.localizedDescription)")
                }
            }
        }
    }
}
