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

    // MARK: - Achievement Checking
    
    /// Checks all milestones and unlocks any that are newly achieved.
    /// This method queries each WritingMilestone's `isAchieved()` method asynchronously.
    /// Only triggers cloud sync once if any new achievements are unlocked.
    func checkForAchievements(at date: Date = Date()) async {
        var newlyUnlocked: [String] = []
        
        for milestone in WritingMilestone.allMilestones {
            // Skip if already unlocked
            if unlockedAchievements.contains(milestone.id) {
                continue
            }
            
            do {
                if try await milestone.isAchieved() {
                    newlyUnlocked.append(milestone.id)
                }
            } catch {
                print("❌ Error checking achievement \(milestone.id): \(error.localizedDescription)")
            }
        }

        guard !newlyUnlocked.isEmpty else { return }

        await MainActor.run {
            for id in newlyUnlocked {
                unlockedAchievements.insert(id)
            }
            UserDefaults.standard.set(Array(unlockedAchievements), forKey: achievementsKey)
        }

        // Save all new achievements to CloudKit once
        Task.detached(priority: .background) { [newlyUnlocked, self] in
            for id in newlyUnlocked {
                do {
                    try await cloudKitManager.saveAchievement(id)
                } catch {
                    print("❌ Failed to save achievement \(id) to CloudKit: \(error.localizedDescription)")
                }
            }
            await self.syncWithCloud()
        }

        // Post notifications for all new achievements on main thread
        await MainActor.run {
            for id in newlyUnlocked {
                NotificationCenter.default.post(
                    name: Notification.Name("AchievementUnlocked"),
                    object: nil,
                    userInfo: ["achievementId": id]
                )
            }
        }
    }

    /// Checks and unlocks all milestones that a user qualifies for.
    /// Call this after app launch and iCloud sync to ensure milestones are properly granted.
    func checkAllMilestones() async {
        print("🏆 Checking all milestones...")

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

        // Trigger sync with cloud to merge and update
        Task.detached(priority: .background) {
            await self.syncWithCloud()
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

            await mergeAndSyncAchievements(local: self.unlockedAchievements, cloud: Set(cloudAchievements))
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

    private func mergeAndSyncAchievements(local: Set<String>, cloud: Set<String>) async {
        let merged = local.union(cloud)
        await MainActor.run {
            self.unlockedAchievements = merged
            UserDefaults.standard.set(Array(merged), forKey: achievementsKey)
        }
        do {
            // Save to CloudKit
            let predicate = NSPredicate(format: "userIdentifier == %@", "default")
            let query = CKQuery(recordType: "Achievements", predicate: predicate)
            let records = try await cloudKitManager.fetchRecords(query: query)
            let record: CKRecord
            if let existing = records.first {
                record = existing
            } else {
                record = CKRecord(recordType: "Achievements")
                record["userIdentifier"] = "default" as CKRecordValue
            }
            record["unlockedAchievements"] = Array(merged) as CKRecordValue
            try await cloudKitManager.saveRecord(record)
            print("✅ Merged achievements synced to CloudKit")
        } catch {
            print("❌ Failed to save merged achievements: \(error.localizedDescription)")
        }
    }
}
