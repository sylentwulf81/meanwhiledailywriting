import Foundation
import CloudKit

class HabitsManager {
    static let shared = HabitsManager()
    private let cloudKitManager = CloudKitManager.shared
    
    // Keys for UserDefaults
    private let lastWritingDateKey = "lastWritingDate"
    private let currentStreakKey = "currentStreak"
    private let longestStreakKey = "longestStreak"
    private let lifetimeWritingDaysKey = "lifetimeWritingDays"
    private let writtenDatesKey = "writtenDates"
    private let lastSyncKey = "lastHabitSync"
    
    // Date formatter for consistent Date serialization
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    private init() {
        // Initial sync when HabitsManager is created
        Task {
            do {
                try await syncWithCloud()
            } catch {
                print("Initial habits sync error: \(error)")
            }
        }
    }
    
    // MARK: - Public Properties
    
    // Current consecutive streak
    var currentStreak: Int {
        UserDefaults.standard.integer(forKey: currentStreakKey)
    }
    
    // Longest consecutive streak ever achieved
    var longestStreak: Int {
        UserDefaults.standard.integer(forKey: longestStreakKey)
    }
    
    // Total lifetime writing days (cumulative, doesn't reset)
    var lifetimeWritingDays: Int {
        UserDefaults.standard.integer(forKey: lifetimeWritingDaysKey)
    }
    
    // Get the most recent writing date
    var lastWritingDate: Date? {
        UserDefaults.standard.object(forKey: lastWritingDateKey) as? Date
    }
    
    // Get all dates on which the user has written
    var writtenDates: [Date] {
        if let dateStrings = UserDefaults.standard.stringArray(forKey: writtenDatesKey) {
            return dateStrings.compactMap { dateFormatter.date(from: $0) }
        }
        return []
    }
    
    // MARK: - Public Methods
    
    // Call this when user completes a writing session
    func recordWritingForToday() {
        let today = Calendar.current.startOfDay(for: Date())
        
        // Get current dates
        var dates = writtenDates
        
        // Check if we've already recorded today
        let alreadyRecordedToday = dates.contains(where: { Calendar.current.isDate($0, inSameDayAs: today) })
        if alreadyRecordedToday {
            return // Already counted today's writing
        }
        
        // Add today to the written dates
        dates.append(today)
        
        // Convert dates to strings and save
        let dateStrings = dates.map { dateFormatter.string(from: $0) }
        UserDefaults.standard.set(dateStrings, forKey: writtenDatesKey)
        
        // Increment lifetime days (the simple cumulative count)
        let newLifetimeDays = lifetimeWritingDays + 1
        UserDefaults.standard.set(newLifetimeDays, forKey: lifetimeWritingDaysKey)
        
        // Update consecutive streak
        updateConsecutiveStreak(today: today)
        
        // Save last writing date
        UserDefaults.standard.set(today, forKey: lastWritingDateKey)
        
        // Clear milestone cache since data has changed
        WritingMilestone.clearAchievementCache()
        
        // Check for achievements
        AchievementsManager.shared.checkForAchievements(at: Date())
        
        // Sync changes to CloudKit
        Task {
            do {
                try await syncToCloud()
            } catch {
                print("Failed to sync writing session: \(error.localizedDescription)")
            }
        }
    }
    
    // Reset all streak data (for testing or on user request)
    func resetAllData() {
        // Use a more direct approach to remove UserDefaults
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: lastWritingDateKey)
        defaults.removeObject(forKey: currentStreakKey)
        defaults.removeObject(forKey: longestStreakKey)
        defaults.removeObject(forKey: lifetimeWritingDaysKey)
        defaults.removeObject(forKey: writtenDatesKey)
        
        // Force synchronize to ensure changes are saved immediately
        defaults.synchronize()
        
        // Clear milestone cache
        WritingMilestone.clearAchievementCache()
        
        // Sync reset to CloudKit
        Task {
            do {
                try await syncToCloud()
            } catch {
                print("Failed to sync reset to cloud: \(error.localizedDescription)")
            }
        }
        
        // Post a notification that data was reset so views can refresh
        NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
    }
    
    // Get writing stats for a given month/year
    func getMonthlyStats(month: Int, year: Int) -> MonthlyStats {
        let dates = writtenDates
        let calendar = Calendar.current
        
        let daysInMonth = calendar.range(of: .day, in: .month, for: getDate(year: year, month: month))?.count ?? 30
        var daysWritten = 0
        
        for date in dates {
            let components = calendar.dateComponents([.year, .month], from: date)
            if components.year == year && components.month == month {
                daysWritten += 1
            }
        }
        
        return MonthlyStats(
            daysInMonth: daysInMonth,
            daysWritten: daysWritten,
            completionPercentage: Float(daysWritten) / Float(daysInMonth)
        )
    }
    
    // MARK: - CloudKit Sync Methods
    
    private func syncToCloud() async throws {
        guard cloudKitManager.useCloudStorage && !cloudKitManager.isInPreviewMode() else { return }
        
        // Create a record with the current habits data
        let record = CKRecord(recordType: "HabitsData", recordID: CKRecord.ID(recordName: "HabitsData"))
        record["currentStreak"] = currentStreak as CKRecordValue
        record["longestStreak"] = longestStreak as CKRecordValue
        record["lifetimeWritingDays"] = lifetimeWritingDays as CKRecordValue
        record["lastWritingDate"] = lastWritingDate as? CKRecordValue
        record["writtenDates"] = writtenDates.map { dateFormatter.string(from: $0) } as CKRecordValue
        
        // Save to CloudKit using CloudKitManager
        try await cloudKitManager.saveRecord(record)
        UserDefaults.standard.set(Date(), forKey: lastSyncKey)
        
        print("✅ Successfully synced habits data to CloudKit")
        print("📊 Synced data - Streak: \(currentStreak), Lifetime: \(lifetimeWritingDays), Written Dates: \(writtenDates.count)")
    }
    
    func syncWithCloud() async throws {
        guard cloudKitManager.useCloudStorage && !cloudKitManager.isInPreviewMode() else { return }
        
        let predicate = NSPredicate(value: true)
        let query = CKQuery(recordType: "HabitsData", predicate: predicate)
        
        // Query CloudKit using CloudKitManager
        let records = try await cloudKitManager.fetchRecords(query: query)
        
        // If no record exists yet, create one with current local data
        if records.isEmpty {
            print("📝 No habits data found in CloudKit, creating initial record...")
            try await syncToCloud()
            return
        }
        
        guard let record = records.first else { return }
        
        // Update local data with cloud data
        await MainActor.run {
            var dataChanged = false
            
            if let cloudStreak = record["currentStreak"] as? Int {
                if cloudStreak != currentStreak {
                    UserDefaults.standard.set(cloudStreak, forKey: currentStreakKey)
                    dataChanged = true
                }
            }
            
            if let cloudLongestStreak = record["longestStreak"] as? Int {
                if cloudLongestStreak != longestStreak {
                    UserDefaults.standard.set(cloudLongestStreak, forKey: longestStreakKey)
                    dataChanged = true
                }
            }
            
            if let cloudLifetimeWritingDays = record["lifetimeWritingDays"] as? Int {
                if cloudLifetimeWritingDays != lifetimeWritingDays {
                    UserDefaults.standard.set(cloudLifetimeWritingDays, forKey: lifetimeWritingDaysKey)
                    dataChanged = true
                }
            }
            
            if let cloudLastWritingDate = record["lastWritingDate"] as? Date {
                if cloudLastWritingDate != lastWritingDate {
                    UserDefaults.standard.set(cloudLastWritingDate, forKey: lastWritingDateKey)
                    dataChanged = true
                }
            }
            
            if let cloudWrittenDates = record["writtenDates"] as? [String] {
                let currentDates = writtenDates.map { dateFormatter.string(from: $0) }
                if cloudWrittenDates != currentDates {
                    UserDefaults.standard.set(cloudWrittenDates, forKey: writtenDatesKey)
                    dataChanged = true
                }
            }
            
            if dataChanged {
                // Clear milestone cache since data has changed
                WritingMilestone.clearAchievementCache()
                
                print("📱 Updated local habits data from cloud")
                print("📊 Current data - Streak: \(currentStreak), Lifetime: \(lifetimeWritingDays), Written Dates: \(writtenDates.count)")
                // Notify views to refresh
                NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
                
                // Check for achievements after data has been updated
                Task {
                    await AchievementsManager.shared.syncWithCloud()
                    
                    // Delay slightly to ensure the sync completes
                    try? await Task.sleep(nanoseconds: 1 * 1_000_000_000)
                    AchievementsManager.shared.checkAllMilestones()
                }
            } else {
                print("📱 Local habits data is already up to date")
            }
            
            UserDefaults.standard.set(Date(), forKey: lastSyncKey)
        }
    }
    
    // MARK: - Private Methods
    
    private func updateConsecutiveStreak(today: Date) {
        let calendar = Calendar.current
        
        // Get last writing date
        guard let lastDate = lastWritingDate else {
            // First time writing, streak is 1
            UserDefaults.standard.set(1, forKey: currentStreakKey)
            UserDefaults.standard.set(1, forKey: longestStreakKey)
            return
        }
        
        // Check if last writing day was yesterday
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let daysBetween = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastDate), to: calendar.startOfDay(for: today)).day!
        
        var newCurrentStreak = 0
        
        if daysBetween == 1 || calendar.isDate(lastDate, inSameDayAs: yesterday) {
            // Last wrote yesterday, increment streak
            newCurrentStreak = currentStreak + 1
        } else if calendar.isDate(lastDate, inSameDayAs: today) {
            // Last wrote today, maintain streak
            newCurrentStreak = currentStreak
        } else {
            // Streak broken, start over with 1
            newCurrentStreak = 1
        }
        
        // Save new current streak
        UserDefaults.standard.set(newCurrentStreak, forKey: currentStreakKey)
        
        // Update longest streak if needed
        if newCurrentStreak > longestStreak {
            UserDefaults.standard.set(newCurrentStreak, forKey: longestStreakKey)
        }
    }
    
    private func getDate(year: Int, month: Int, day: Int = 1) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar.current.date(from: components) ?? Date()
    }
}

// Helper struct for monthly stats
struct MonthlyStats {
    let daysInMonth: Int
    let daysWritten: Int
    let completionPercentage: Float
} 