import Foundation

@MainActor
class EntryStore {
    static let shared = EntryStore()
    private let userDefaults = UserDefaults.standard
    private let entriesKey = "writingEntries"

    @Published private(set) var entries: [WritingEntry] = []
    
    private init() {
        // Load entries synchronously from local storage immediately
        loadEntriesFromStorage()
    }
    
    /// Loads entries from persistent storage synchronously during initialization
    private func loadEntriesFromStorage() {
        if let data = userDefaults.data(forKey: entriesKey),
           let decoded = try? JSONDecoder().decode([WritingEntry].self, from: data) {
            entries = decoded.sorted { $0.date > $1.date }
            print("📱 Loaded \(entries.count) entries from local storage")
        } else {
            entries = []
            print("📱 No local entries found, starting with empty array")
        }
    }

    /// Loads entries from persistent storage asynchronously and updates the published array.
    /// This is now mainly used for refresh operations since init() loads data immediately.
    func loadEntriesAsync() async {
        loadEntriesFromStorage()
    }
    
    func saveEntry(_ entry: WritingEntry) {
        entries.insert(entry, at: 0)
        saveEntries()
    }
    
    func updateEntry(_ entry: WritingEntry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            // Only insert if not already present
            // Check for duplicate content to prevent similar entries with different IDs
            let hasSimilarEntry = entries.contains { existingEntry in
                // Check for similar content, date and prompt
                let sameContent = existingEntry.content == entry.content
                let samePrompt = existingEntry.prompt == entry.prompt
                let sameDate = Calendar.current.isDate(existingEntry.date, inSameDayAs: entry.date)
                
                return sameContent && samePrompt && sameDate
            }
            
            if !hasSimilarEntry {
                entries.insert(entry, at: 0)
                print("📝 Added new entry: \(entry.id)")
            } else {
                print("⚠️ Skipped adding duplicate entry with ID: \(entry.id)")
            }
        }
        saveEntries()
    }
    
    func deleteEntry(_ entry: WritingEntry) {
        entries.removeAll { $0.id == entry.id }
        saveEntries()
    }
    
    func clearEntries() {
        entries.removeAll()
        saveEntries()
    }
    
    private func saveEntries() {
        if let encoded = try? JSONEncoder().encode(entries) {
            userDefaults.set(encoded, forKey: entriesKey)
            
            // Update the daily entry cache
            let calendar = Calendar.current
            let hasTodayEntry = entries.contains { entry in
                entry.writingMode == .dailyHabit && calendar.isDateInToday(entry.date)
            }
            userDefaults.set(hasTodayEntry, forKey: "hasDailyHabitEntryForToday")
        }
    }
    
    // Helper methods for filtering entries
    func getDailyHabitEntries() async -> [WritingEntry] {
        return entries.filter { $0.writingMode == .dailyHabit }
            .sorted { $0.date > $1.date }
    }
    
    func getStorytellerEntries() async -> [WritingEntry] {
        return entries.filter { $0.writingMode == .storyteller }
            .sorted { $0.date > $1.date }
    }
    
    func hasDailyHabitEntryForToday() async -> Bool {
        let calendar = Calendar.current
        let hasEntry = entries.contains { entry in
            entry.writingMode == .dailyHabit && calendar.isDateInToday(entry.date)
        }
        UserDefaults.standard.set(hasEntry, forKey: "hasDailyHabitEntryForToday")
        return hasEntry
    }

    // Method to replace all entries
    func setEntries(_ newEntries: [WritingEntry]) {
        self.entries = newEntries.sorted { $0.date > $1.date } // Ensure sorting
        self.saveEntries()
    }
} 
