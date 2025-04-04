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
            id: "beta_tester",
            name: "Early Supporter",
            description: "One of the first to believe in Meanwhile",
            category: .special,
            requirement: 1,
            iconName: "star.bubble.fill"
        ),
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
    
    func checkForAchievements(at date: Date = Date()) async {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        
        // Early Bird
        if hour < 9 {
            await unlockAchievement("early_bird")
        }
        
        // Night Owl
        if hour >= 22 {
            await unlockAchievement("night_owl")
        }
        
        // Weekend Warrior
        let weekday = calendar.component(.weekday, from: date)
        if weekday == 1 || weekday == 7 { // Sunday or Saturday
            let otherWeekendDay = weekday == 1 ? 7 : 1
            let writtenDates = await HabitsManager.shared.writtenDates
            
            // Check if user has written on the other weekend day this week
            let hasWrittenOtherDay = writtenDates.contains { otherDate in
                let otherWeekday = calendar.component(.weekday, from: otherDate)
                return otherWeekday == otherWeekendDay &&
                       calendar.isDate(otherDate, equalTo: date, toGranularity: .weekOfYear)
            }
            
            if hasWrittenOtherDay {
                await unlockAchievement("weekend_warrior")
            }
        }
        
        // Perfect Week
        let currentStreak = await HabitsManager.shared.currentStreak
        if currentStreak >= 7 {
            await unlockAchievement("perfect_week")
        }
        
        // Monthly Master
        let writtenDates = await HabitsManager.shared.writtenDates
        let writtenDaysThisMonth = writtenDates.filter {
            calendar.isDate($0, equalTo: date, toGranularity: .month)
        }.count
        
        if writtenDaysThisMonth >= 30 {
            await unlockAchievement("monthly_master")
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
            await unlockAchievement("seasonal_scribe")
        }
        
        // Comeback King
        if let lastDate = await HabitsManager.shared.lastWritingDate,
           let daysSinceLastWrite = calendar.dateComponents([.day], from: lastDate, to: date).day,
           daysSinceLastWrite >= 7 {
            await unlockAchievement("comeback_king")
        }
        
        // Double Session (check if already written today)
        let hasWrittenToday = writtenDates.contains {
            calendar.isDate($0, inSameDayAs: date)
        }
        if hasWrittenToday {
            await unlockAchievement("double_session")
        }
    }
    
    /// Checks and unlocks all milestones that a user qualifies for
    /// Call this after app launch and iCloud sync to ensure milestones are properly granted
    func checkAllMilestones() async {
        print("🏆 Checking all milestones...")
        
        // --- Check for Early Supporter Badge --- 
        if !unlockedAchievements.contains("beta_tester") { // Only check if not already unlocked
            if let currentUserRecordName = await cloudKitManager.getUserRecordName() {
                // Check against Supabase instead of hardcoded list
                if await SupabaseManager.shared.isEarlySupporter(cloudKitRecordName: currentUserRecordName) {
                    print("🌟 Found Early Supporter: \(currentUserRecordName)")
                    await unlockAchievement("beta_tester")
                }
            }
        }
        // -------------------------------------
        
        // Get habits data once to avoid multiple async calls
        let habits = await HabitsManager.shared
        let currentStreak = await habits.currentStreak
        let longestStreak = await habits.longestStreak
        
        // Check streak milestones in parallel
        await withTaskGroup(of: Void.self) { group in
            for milestone in WritingMilestone.allMilestones.filter({ $0.category == .streaks }) {
                group.addTask {
                    if (currentStreak >= milestone.requirement || longestStreak >= milestone.requirement) &&
                       !self.unlockedAchievements.contains(milestone.id) {
                        print("🎯 Qualifying for streak milestone: \(milestone.name)")
                        await self.unlockAchievement(milestone.id)
                    }
                }
            }
        }
        
        // Check other milestones that don't require heavy computation
        for milestone in WritingMilestone.allMilestones {
            if !WritingMilestone.allMilestones.filter({ $0.category == .streaks }).contains(where: { $0.id == milestone.id }) {
                if !unlockedAchievements.contains(milestone.id) {
                    await unlockAchievement(milestone.id)
                }
            }
        }
    }
    
    // MARK: - Achievement Management
    
    func unlockAchievement(_ id: String) async {
        guard !unlockedAchievements.contains(id) else { return }
        
        // Update local state immediately
        await MainActor.run {
            unlockedAchievements.insert(id)
            UserDefaults.standard.set(Array(unlockedAchievements), forKey: achievementsKey)
        }
        
        // Save to CloudKit in the background without awaiting
        Task.detached(priority: .background) {
            do {
                try await self.cloudKitManager.saveAchievement(id)
            } catch {
                print("❌ Failed to save achievement to CloudKit: \(error.localizedDescription)")
            }
        }
        
        // Post notification on main thread
        await MainActor.run {
            NotificationCenter.default.post(
                name: Notification.Name("AchievementUnlocked"),
                object: nil,
                userInfo: ["achievementId": id]
            )
        }
    }
    
    // MARK: - CloudKit Sync
    
    private func syncToCloud() async {
        let useCloudStorage = cloudKitManager.useCloudStorage
        
        guard useCloudStorage else { return }
        
        do {
            // Create a unique identifier field instead of relying on recordName
            let predicate = NSPredicate(format: "userIdentifier == %@", "default")
            let query = CKQuery(recordType: "Achievements", predicate: predicate)
            var record: CKRecord
            
            let records = try await cloudKitManager.fetchRecords(query: query)
            if let existingRecord = records.first {
                // Update existing record
                record = existingRecord
            } else {
                // Create new record
                record = CKRecord(recordType: "Achievements")
                record["userIdentifier"] = "default" as CKRecordValue
            }
            
            // Update record with current achievements
            record["unlockedAchievements"] = Array(unlockedAchievements) as CKRecordValue
            
            try await cloudKitManager.saveRecord(record)
            print("✅ Synced achievements to CloudKit")
        } catch {
            print("❌ Failed to sync achievements: \(error.localizedDescription)")
        }
    }
    
    // Sync achievements with CloudKit
    func syncWithCloud() async {
        guard cloudKitManager.useCloudStorage else { return }
        
        do {
            print("🔄 Starting achievements sync with iCloud...")
            let cloudAchievements = try await fetchAchievements()
            
            // Update local achievements with cloud data
            await MainActor.run {
                unlockedAchievements = Set(cloudAchievements)
                // Save to UserDefaults
                UserDefaults.standard.set(Array(unlockedAchievements), forKey: achievementsKey)
            }
            print("✅ Achievements sync completed")
        } catch {
            print("❌ Achievements sync failed: \(error.localizedDescription)")
        }
    }
    
    // Fetch achievements from CloudKit
    private func fetchAchievements() async throws -> [String] {
        let predicate = NSPredicate(format: "userIdentifier == %@", "default")
        let query = CKQuery(recordType: "Achievements", predicate: predicate)
        
        do {
            let records = try await cloudKitManager.fetchRecords(query: query)
            guard let record = records.first,
                  let achievements = record["unlockedAchievements"] as? [String] else {
                print("ℹ️ No achievements found in CloudKit")
                return []
            }
            
            print("📥 Fetched \(achievements.count) achievements from iCloud")
            return achievements
        } catch {
            print("❌ Failed to fetch achievements: \(error.localizedDescription)")
            throw error
        }
    }
} 
