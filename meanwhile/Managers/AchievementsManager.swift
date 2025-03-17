import Foundation
import CloudKit

class AchievementsManager: ObservableObject {
    static let shared = AchievementsManager()
    private let cloudKitManager = CloudKitManager.shared
    
    @Published private(set) var unlockedAchievements: Set<String> = []
    
    private let achievementsKey = "unlockedAchievements"
    
    private init() {
        // Load saved achievements
        if let saved = UserDefaults.standard.array(forKey: achievementsKey) as? [String] {
            unlockedAchievements = Set(saved)
        }
    }
    
    // MARK: - Special Achievements
    
    static let specialAchievements: [WritingMilestone] = [
        WritingMilestone(
            id: "early_bird",
            name: "Early Bird",
            description: "Write before 9 AM",
            category: .special,
            requirement: 1,
            iconName: "sunrise.fill"
        ),
        WritingMilestone(
            id: "night_owl",
            name: "Night Owl",
            description: "Write after 10 PM",
            category: .special,
            requirement: 1,
            iconName: "moon.stars.fill"
        ),
        WritingMilestone(
            id: "weekend_warrior",
            name: "Weekend Warrior",
            description: "Write both Saturday and Sunday",
            category: .special,
            requirement: 1,
            iconName: "calendar.badge.clock"
        ),
        WritingMilestone(
            id: "perfect_week",
            name: "Perfect Week",
            description: "Write 7 days in a row",
            category: .special,
            requirement: 1,
            iconName: "checkmark.seal.fill"
        ),
        WritingMilestone(
            id: "monthly_master",
            name: "Monthly Master",
            description: "Write 30 days in a month",
            category: .special,
            requirement: 1,
            iconName: "calendar.badge.exclamationmark"
        ),
        WritingMilestone(
            id: "seasonal_scribe",
            name: "Seasonal Scribe",
            description: "Write every month in a season",
            category: .special,
            requirement: 1,
            iconName: "leaf.fill"
        ),
        WritingMilestone(
            id: "comeback_king",
            name: "Comeback King",
            description: "Resume writing after a 7+ day break",
            category: .special,
            requirement: 1,
            iconName: "arrow.counterclockwise.circle.fill"
        ),
        WritingMilestone(
            id: "double_session",
            name: "Double Session",
            description: "Write twice in one day",
            category: .special,
            requirement: 1,
            iconName: "2.circle.fill"
        )
    ]
    
    // MARK: - Achievement Checking
    
    func checkForAchievements(at date: Date = Date()) {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        
        // Early Bird
        if hour < 9 {
            unlockAchievement("early_bird")
        }
        
        // Night Owl
        if hour >= 22 {
            unlockAchievement("night_owl")
        }
        
        // Weekend Warrior
        let weekday = calendar.component(.weekday, from: date)
        if weekday == 1 || weekday == 7 { // Sunday or Saturday
            let otherWeekendDay = weekday == 1 ? 7 : 1
            let writtenDates = HabitsManager.shared.writtenDates
            
            // Check if user has written on the other weekend day this week
            let hasWrittenOtherDay = writtenDates.contains { otherDate in
                let otherWeekday = calendar.component(.weekday, from: otherDate)
                return otherWeekday == otherWeekendDay &&
                       calendar.isDate(otherDate, equalTo: date, toGranularity: .weekOfYear)
            }
            
            if hasWrittenOtherDay {
                unlockAchievement("weekend_warrior")
            }
        }
        
        // Perfect Week
        if HabitsManager.shared.currentStreak >= 7 {
            unlockAchievement("perfect_week")
        }
        
        // Monthly Master
        let writtenDates = HabitsManager.shared.writtenDates
        let writtenDaysThisMonth = writtenDates.filter {
            calendar.isDate($0, equalTo: date, toGranularity: .month)
        }.count
        
        if writtenDaysThisMonth >= 30 {
            unlockAchievement("monthly_master")
        }
        
        // Seasonal Scribe
        let season = calendar.component(.quarter, from: date)
        var hasWrittenAllMonths = true
        for month in ((season - 1) * 3 + 1)...((season - 1) * 3 + 3) {
            let hasWrittenInMonth = writtenDates.contains { date in
                let dateMonth = calendar.component(.month, from: date)
                return dateMonth == month
            }
            if !hasWrittenInMonth {
                hasWrittenAllMonths = false
                break
            }
        }
        
        if hasWrittenAllMonths {
            unlockAchievement("seasonal_scribe")
        }
        
        // Comeback King
        if let lastDate = HabitsManager.shared.lastWritingDate,
           let daysSinceLastWrite = calendar.dateComponents([.day], from: lastDate, to: date).day,
           daysSinceLastWrite >= 7 {
            unlockAchievement("comeback_king")
        }
        
        // Double Session (check if already written today)
        let hasWrittenToday = writtenDates.contains {
            calendar.isDate($0, inSameDayAs: date)
        }
        if hasWrittenToday {
            unlockAchievement("double_session")
        }
    }
    
    /// Checks and unlocks all milestones that a user qualifies for
    /// Call this after app launch and iCloud sync to ensure milestones are properly granted
    func checkAllMilestones() {
        print("🏆 Checking all milestones...")
        let habits = HabitsManager.shared
        
        // Check streak milestones
        for milestone in WritingMilestone.streakMilestones {
            if (habits.currentStreak >= milestone.requirement || habits.longestStreak >= milestone.requirement) &&
               !unlockedAchievements.contains(milestone.id) {
                print("🎯 Qualifying for streak milestone: \(milestone.name)")
                unlockAchievement(milestone.id)
            }
        }
        
        // Check lifetime milestones
        for milestone in WritingMilestone.lifetimeMilestones {
            if habits.lifetimeWritingDays >= milestone.requirement &&
               !unlockedAchievements.contains(milestone.id) {
                print("🎯 Qualifying for lifetime milestone: \(milestone.name)")
                unlockAchievement(milestone.id)
            }
        }
        
        // For special achievements, check specific conditions similar to checkForAchievements
        // Early Bird - check if any entries were written before 9 AM
        let calendar = Calendar.current
        let writtenDates = habits.writtenDates
        
        // Weekend Warrior - check if written on both Saturday and Sunday in any week
        var hasWrittenOnSaturday = false
        var hasWrittenOnSunday = false
        
        for date in writtenDates {
            let hour = calendar.component(.hour, from: date)
            let weekday = calendar.component(.weekday, from: date)
            
            // Early Bird check
            if hour < 9 && !unlockedAchievements.contains("early_bird") {
                unlockAchievement("early_bird")
            }
            
            // Night Owl check
            if hour >= 22 && !unlockedAchievements.contains("night_owl") {
                unlockAchievement("night_owl")
            }
            
            // Weekend Warrior check
            if weekday == 1 { // Sunday
                hasWrittenOnSunday = true
            } else if weekday == 7 { // Saturday
                hasWrittenOnSaturday = true
            }
        }
        
        if hasWrittenOnSaturday && hasWrittenOnSunday && !unlockedAchievements.contains("weekend_warrior") {
            unlockAchievement("weekend_warrior")
        }
        
        // Perfect Week - check if streak has ever been 7+ days
        if habits.longestStreak >= 7 && !unlockedAchievements.contains("perfect_week") {
            unlockAchievement("perfect_week")
        }
        
        // Monthly Master - check if there was ever a month with 30+ days written
        let groupedByMonth = Dictionary(grouping: writtenDates) { date in
            let components = calendar.dateComponents([.year, .month], from: date)
            return "\(components.year!)-\(components.month!)"
        }
        
        for (_, datesInMonth) in groupedByMonth {
            if datesInMonth.count >= 30 && !unlockedAchievements.contains("monthly_master") {
                unlockAchievement("monthly_master")
                break
            }
        }
        
        // Check for double sessions on the same day
        let groupedByDay = Dictionary(grouping: writtenDates) { date in
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"
            return dateFormatter.string(from: date)
        }
        
        for (_, datesInDay) in groupedByDay {
            if datesInDay.count >= 2 && !unlockedAchievements.contains("double_session") {
                unlockAchievement("double_session")
                break
            }
        }
        
        print("✅ Milestone check completed")
    }
    
    // MARK: - Achievement Management
    
    private func unlockAchievement(_ id: String) {
        guard !unlockedAchievements.contains(id) else {
            print("📝 Achievement already unlocked: \(id)")
            return
        }
        
        unlockedAchievements.insert(id)
        UserDefaults.standard.set(Array(unlockedAchievements), forKey: achievementsKey)
        
        // Clear achievement cache to force recalculation
        WritingMilestone.clearAchievementCache()
        
        print("🏆 Achievement unlocked: \(id)")
        
        // Post notification for UI update
        NotificationCenter.default.post(
            name: Notification.Name("AchievementUnlocked"),
            object: nil,
            userInfo: ["achievementId": id]
        )
        
        // Sync to CloudKit
        Task {
            await syncToCloud()
        }
    }
    
    // MARK: - CloudKit Sync
    
    private func syncToCloud() async {
        guard cloudKitManager.useCloudStorage && !cloudKitManager.isInPreviewMode() else { return }
        
        do {
            let record = CKRecord(recordType: "Achievements", recordID: CKRecord.ID(recordName: "UserAchievements"))
            record["unlockedAchievements"] = Array(unlockedAchievements) as CKRecordValue
            
            try await cloudKitManager.saveRecord(record)
        } catch {
            print("❌ Failed to sync achievements: \(error.localizedDescription)")
        }
    }
    
    func syncWithCloud() async {
        guard cloudKitManager.useCloudStorage && !cloudKitManager.isInPreviewMode() else { return }
        
        do {
            let predicate = NSPredicate(value: true)
            let query = CKQuery(recordType: "Achievements", predicate: predicate)
            
            let records = try await cloudKitManager.fetchRecords(query: query)
            guard let record = records.first,
                  let achievements = record["unlockedAchievements"] as? [String] else { return }
            
            await MainActor.run {
                let oldAchievements = unlockedAchievements
                unlockedAchievements = Set(achievements)
                UserDefaults.standard.set(achievements, forKey: achievementsKey)
                
                // Clear cache if achievements have changed
                if oldAchievements != unlockedAchievements {
                    WritingMilestone.clearAchievementCache()
                }
                
                // After syncing with cloud, check for any milestones that should be awarded
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                    self?.checkAllMilestones()
                }
            }
        } catch {
            print("❌ Failed to sync achievements: \(error.localizedDescription)")
        }
    }
} 