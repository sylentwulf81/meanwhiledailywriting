import Foundation
import CloudKit
import Combine

// Single data structure to hold all habit information
struct HabitsData {
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    var lastWritingDate: Date?
    var writtenDates: [Date] = []
    
    var lifetimeWritingDays: Int {
        writtenDates.count
    }
    
    static func loadFromDefaults() -> HabitsData {
        let defaults = UserDefaults.standard
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        var data = HabitsData()
        
        if let dateStrings = defaults.stringArray(forKey: "writtenDates") {
            data.writtenDates = dateStrings.compactMap { dateFormatter.date(from: $0) }
        }
        
        data.currentStreak = defaults.integer(forKey: "currentStreak")
        data.longestStreak = defaults.integer(forKey: "longestStreak")
        data.lastWritingDate = defaults.object(forKey: "lastWritingDate") as? Date
        
        return data
    }
}

@MainActor
class HabitsManager {
    static let shared = HabitsManager()
    
    private var habitsData = HabitsData()
    private let entryStore = EntryStore.shared
    
    // Public accessors for habitsData properties
    var writtenDates: [Date] { habitsData.writtenDates }
    private let userDefaults = UserDefaults.standard
    private let cloudKitManager = CloudKitManager.shared
    
    private enum LoadState {
        case notLoaded
        case loaded
        case error(Error)
    }
    
    private var loadState: LoadState = .notLoaded
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    private init() {
        // Load initial data from UserDefaults (might be empty/stale after reinstall)
        habitsData = HabitsData.loadFromDefaults()
        loadState = .notLoaded // Mark as not fully loaded initially
        
        // Immediately trigger a background sync with EntryStore data
        Task {
            do {
                try await syncWithEntriesData()
                // Mark as loaded *after* the initial sync attempt
                await MainActor.run {
                    self.loadState = .loaded
                    // Notify UI that initial potentially correct data is loaded
                    NotificationCenter.default.post(name: Notification.Name("HabitsDataChanged"), object: nil)
                }
            } catch {
                // Mark as error if the initial sync fails
                await MainActor.run {
                    self.loadState = .error(error)
                }
                print("Error during initial HabitsManager sync: \(error)")
            }
        }
    }
    
    // MARK: - Public Interface
    
    static func resetAllData() async throws {
        // Reset all habit data
        shared.habitsData = HabitsData()
        shared.loadState = .loaded
        
        // Clear UserDefaults
        shared.userDefaults.removeObject(forKey: "currentStreak")
        shared.userDefaults.removeObject(forKey: "longestStreak")
        shared.userDefaults.removeObject(forKey: "lifetimeWritingDays")
        shared.userDefaults.removeObject(forKey: "lastWritingDate")
        shared.userDefaults.removeObject(forKey: "writtenDates")
        
        // Save empty data
        shared.saveToUserDefaults()
        
        // Sync with cloud if needed
        try await shared.syncToCloud()
        
        // Notify observers
        NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
    }
    
    func refreshData() async throws {
        try await syncWithEntriesData()
    }
    
    func recordWritingForToday() async throws {
        try await ensureDataLoaded()
        
        let today = Calendar.current.startOfDay(for: Date())
        guard !habitsData.writtenDates.contains(where: {
            Calendar.current.isDate($0, inSameDayAs: today)
        }) else { return }
        
        var updatedDates = habitsData.writtenDates
        updatedDates.append(today)
        
        let newStreak = calculateNewStreak(
            dates: updatedDates,
            today: today,
            currentStreak: habitsData.currentStreak
        )
        
        habitsData.writtenDates = updatedDates
        habitsData.lastWritingDate = today
        habitsData.currentStreak = newStreak
        
        if newStreak > habitsData.longestStreak {
            habitsData.longestStreak = newStreak
        }
        
        saveToUserDefaults()
        try await syncToCloud()
    }
    
    func getStats() async -> (currentStreak: Int, longestStreak: Int, lifetimeWritingDays: Int, lastWritingDate: Date?) {
        do {
            try await ensureDataLoaded()
            return (
                habitsData.currentStreak,
                habitsData.longestStreak,
                habitsData.lifetimeWritingDays,
                habitsData.lastWritingDate
            )
        } catch {
            print("Error loading habits data: \(error)")
            return (0, 0, 0, nil)
        }
    }
    
    // MARK: - Computed Properties
    
    var currentStreak: Int {
        return habitsData.currentStreak
    }
    
    var longestStreak: Int {
        return habitsData.longestStreak
    }
    
    var lifetimeWritingDays: Int {
        return habitsData.lifetimeWritingDays
    }
    
    var lastWritingDate: Date? {
        return habitsData.lastWritingDate
    }
    
    /// Returns true if the user has written before the specified hour (0-23) on any day
    func hasWrittenBefore(hour: Int) -> Bool {
        for date in habitsData.writtenDates {
            let entryHour = Calendar.current.component(.hour, from: date)
            if entryHour < hour {
                return true
            }
        }
        return false
    }

    /// Returns true if the user has written after the specified hour (0-23) on any day
    func hasWrittenAfter(hour: Int) -> Bool {
        for date in habitsData.writtenDates {
            let entryHour = Calendar.current.component(.hour, from: date)
            if entryHour >= hour {
                return true
            }
        }
        return false
    }

    /// Returns the number of non-overlapping 7-day writing streaks
    var numberOf7DayStreaks: Int {
        let sortedDates = habitsData.writtenDates.sorted()
        guard sortedDates.count >= 7 else { return 0 }
        let calendar = Calendar.current
        var count = 0
        var streakStartIndex = 0
        while streakStartIndex + 6 < sortedDates.count {
            var isStreak = true
            for i in 0..<6 {
                let first = sortedDates[streakStartIndex + i]
                let next = sortedDates[streakStartIndex + i + 1]
                if calendar.dateComponents([.day], from: first, to: next).day != 1 {
                    isStreak = false
                    break
                }
            }
            if isStreak {
                count += 1
                streakStartIndex += 7 // Advance to next non-overlapping window
            } else {
                streakStartIndex += 1
            }
        }
        return count
    }

    /// Returns the earliest writing date, or nil if none
    var firstWritingDate: Date? {
        return habitsData.writtenDates.min()
    }
    
    // MARK: - Insight Calculations

    func getTotalWordCount(since startDate: Date? = nil) async -> Int {
        let filteredEntries = await getFilteredEntries(since: startDate)
        return filteredEntries.reduce(0) { $0 + calculateWordCount($1.content) }
    }

    func getTotalSessions(since startDate: Date? = nil) async -> Int {
        let filteredEntries = await getFilteredEntries(since: startDate)
        return filteredEntries.count
    }

    func getAverageWordCount(since startDate: Date? = nil) async -> Int {
        let filteredEntries = await getFilteredEntries(since: startDate)
        let totalSessions = filteredEntries.count
        guard totalSessions > 0 else { return 0 }
        let totalWordCount = filteredEntries.reduce(0) { $0 + calculateWordCount($1.content) }
        return totalWordCount / totalSessions
    }

    func getMostProductiveDay(since startDate: Date? = nil) async -> Int {
        let filteredEntries = await getFilteredEntries(since: startDate)
        guard !filteredEntries.isEmpty else { return Calendar.current.component(.weekday, from: Date()) } // Return current day if no entries

        let sessionsByDay = Dictionary(grouping: filteredEntries, by: { Calendar.current.component(.weekday, from: $0.date) })
        return sessionsByDay.max { a, b in a.value.count < b.value.count }?.key ?? Calendar.current.component(.weekday, from: Date())
    }

    func getMostProductiveHour(since startDate: Date? = nil) async -> Int {
        let filteredEntries = await getFilteredEntries(since: startDate)
        guard !filteredEntries.isEmpty else { return 9 } // Default to 9 AM if no entries

        let sessionsByHour = Dictionary(grouping: filteredEntries, by: { Calendar.current.component(.hour, from: $0.date) })
        return sessionsByHour.max { a, b in a.value.count < b.value.count }?.key ?? 9
    }

    // Helper to get filtered entries based on date
    private func getFilteredEntries(since startDate: Date?) async -> [WritingEntry] {
        let allEntries = entryStore.entries // Access entries directly from the store
        guard let startDate = startDate else {
            return allEntries // No filter, return all
        }
        let calendar = Calendar.current
        let normalizedStart = calendar.startOfDay(for: startDate)
        return allEntries.filter { calendar.startOfDay(for: $0.date) >= normalizedStart }
    }
    
    // Simple word count calculation
    private func calculateWordCount(_ text: String) -> Int {
        let components = text.components(separatedBy: .whitespacesAndNewlines)
        return components.filter { !$0.isEmpty }.count
    }
    
    // MARK: - Private Helpers
    
    private func ensureDataLoaded() async throws {
        switch loadState {
        case .loaded: return
        case .error(let error): throw error
        case .notLoaded:
            do {
                try await syncWithEntriesData()
                loadState = .loaded
            } catch {
                loadState = .error(error)
                throw error
            }
        }
    }
    
    func syncWithEntriesData() async throws {
        let entries = entryStore.entries
        let uniqueDates = Set(entries.map { Calendar.current.startOfDay(for: $0.date) })
        let sortedDates = Array(uniqueDates).sorted()
        
        var newData = HabitsData()
        newData.writtenDates = sortedDates
        newData.lastWritingDate = sortedDates.last
        
        if let lastDate = sortedDates.last {
            newData.currentStreak = calculateStreak(from: sortedDates, endingOn: lastDate)
        }
        
        newData.longestStreak = calculateLongestStreak(from: sortedDates)
        
        habitsData = newData
        saveToUserDefaults()
    }
    
    private func saveToUserDefaults() {
        userDefaults.set(habitsData.currentStreak, forKey: "currentStreak")
        userDefaults.set(habitsData.longestStreak, forKey: "longestStreak")
        userDefaults.set(habitsData.lastWritingDate, forKey: "lastWritingDate")
        
        let dateStrings = habitsData.writtenDates.map { dateFormatter.string(from: $0) }
        userDefaults.set(dateStrings, forKey: "writtenDates")
    }
    
    private func calculateNewStreak(dates: [Date], today: Date, currentStreak: Int) -> Int {
        guard let lastDate = dates.last else { return 1 }
        
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        if calendar.isDate(lastDate, inSameDayAs: yesterday) {
            return currentStreak + 1
        } else if calendar.isDate(lastDate, inSameDayAs: today) {
            return currentStreak
        } else {
            return 1
        }
    }
    
    private func calculateStreak(from dates: [Date], endingOn endDate: Date) -> Int {
        var streak = 0
        let calendar = Calendar.current
        var currentDate = endDate
        
        for date in dates.reversed() {
            if calendar.isDate(date, inSameDayAs: currentDate) {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }
        
        return streak
    }
    
    private func calculateLongestStreak(from dates: [Date]) -> Int {
        var longestStreak = 0
        var currentStreak = 0
        let calendar = Calendar.current
        
        for i in 0..<dates.count {
            if i == 0 {
                currentStreak = 1
            } else {
                let previousDate = dates[i-1]
                let currentDate = dates[i]
                let daysBetween = calendar.dateComponents([.day], from: previousDate, to: currentDate).day ?? 0
                
                if daysBetween == 1 {
                    currentStreak += 1
                } else {
                    currentStreak = 1
                }
            }
            
            longestStreak = max(longestStreak, currentStreak)
        }
        
        return longestStreak
    }
    
    private func syncToCloud() async throws {
        // Implement cloud sync if needed
        // For now, this is a placeholder
    }
    
    // Method to fully sync data
    static func forceFullSync() async throws {
        try await shared.syncWithEntriesData()
        try await shared.syncToCloud()
    }
    
    // Notify views that data was reset - this can be called separately if needed
    func notifyDataReset() {
        // Notify views to refresh
        NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
    }
}

// Helper structs
struct MonthlyStats {
    let daysInMonth: Int
    let daysWritten: Int
    let completionPercentage: Float
}
