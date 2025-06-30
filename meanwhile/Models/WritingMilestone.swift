import Foundation
import SwiftUI

// Enum to categorize different types of milestones
enum MilestoneCategory: String, CaseIterable, Codable {
    case streaks = "Streaks"
    case lifetime = "Lifetime"
    case special = "Special"
}

// Struct to define a milestone
struct WritingMilestone: Identifiable, Codable, CaseIterable, Hashable {
    let id: String
    let name: String
    let description: String
    let category: MilestoneCategory
    let requirement: Int // Days/sessions needed or unused for special
    let iconName: String // SF Symbol name or custom asset name
    
    // Cache for achievement status to prevent repeated calculations
    private static let achievementCacheActor = AchievementCacheActor()
    
    // Static property for CaseIterable conformance
    static var allCases: [WritingMilestone] {
        return allMilestones
    }
    
    actor AchievementCacheActor {
        private var cache: [String: Bool] = [:]
        
        func getCachedStatus(for id: String) -> Bool? {
            return cache[id]
        }
        
        func setCachedStatus(_ status: Bool, for id: String) {
            cache[id] = status
        }
        
        func clearCache() {
            cache = [:]
        }
    }
    
    // Computed property to determine if milestone is achieved
    func isAchieved() async throws -> Bool {
        // Check cache first to avoid repeated calculations
        if let cachedStatus = await WritingMilestone.achievementCacheActor.getCachedStatus(for: id) {
            return cachedStatus
        }
        
        let habits = await HabitsManager.shared
        let status: Bool
        
        switch category {
        case .streaks:
            // A streak milestone is achieved if either:
            // 1. The current streak is at or above the requirement, or
            // 2. The longest streak has ever reached the requirement (persists even if current streak drops)
            let currentStreak = await habits.currentStreak
            let longestStreak = await habits.longestStreak
            let currentStreakAchieved = currentStreak >= requirement
            let longestStreakAchieved = longestStreak >= requirement
            status = currentStreakAchieved || longestStreakAchieved
        case .lifetime:
            let lifetimeDays = await habits.lifetimeWritingDays
            status = lifetimeDays >= requirement
        case .special:
            status = try await Self.checkSpecialMilestoneAchieved(id: id)
        }
        
        // Cache the result
        await WritingMilestone.achievementCacheActor.setCachedStatus(status, for: id)
        return status
    }
    
    // MARK: - Special Milestone Logic
    
    // Internal function to check achievement for special milestones by id
    private static func checkSpecialMilestoneAchieved(id: String) async throws -> Bool {
        let habits = await HabitsManager.shared
        
        switch id {
        case "early_bird":
            // Achieved if user has written before 9 AM at least once
            return await habits.hasWrittenBefore(hour: 9)
        case "night_owl":
            // Achieved if user has written after 10 PM at least once
            return await habits.hasWrittenAfter(hour: 22)
        case "writing_champion":
            // Achieved if user has unlocked all streak milestones
            // i.e., all streak milestones achieved
            for milestone in streakMilestones {
                if !(try await milestone.isAchieved()) {
                    return false
                }
            }
            return true
        case "marathon_writer":
            // Achieved if user has written for 7 consecutive days at least 3 times
            return await habits.numberOf7DayStreaks >= 3
        case "early_adopter":
            // Achieved if user has any Legacy entries (entries without genre1 assigned)
            // This indicates they were writing before the genre system was introduced
            let entryStore = EntryStore.shared
            let allEntries = await entryStore.entries
            return allEntries.contains { entry in
                entry.genre1 == nil || entry.genre1?.isEmpty == true
            }
        default:
            // Unknown special milestone id: default to false
            return false
        }
    }
    
    // Static method to clear the cache when data changes
    static func clearAchievementCache() {
        Task {
            await achievementCacheActor.clearCache()
        }
    }
    
    // Codable conformance
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case category
        case requirement
        case iconName
    }
    
    // Custom encoding to exclude computed property
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(description, forKey: .description)
        try container.encode(category, forKey: .category)
        try container.encode(requirement, forKey: .requirement)
        try container.encode(iconName, forKey: .iconName)
    }
    
    // Custom decoding
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decode(String.self, forKey: .description)
        category = try container.decode(MilestoneCategory.self, forKey: .category)
        requirement = try container.decode(Int.self, forKey: .requirement)
        iconName = try container.decode(String.self, forKey: .iconName)
    }
    
    // Regular initializer
    init(id: String, name: String, description: String, category: MilestoneCategory, requirement: Int, iconName: String) {
        self.id = id
        self.name = name
        self.description = description
        self.category = category
        self.requirement = requirement
        self.iconName = iconName
    }
}

// Extension to define all available milestones
extension WritingMilestone {
    static let allMilestones: [WritingMilestone] = streakMilestones + lifetimeMilestones + specialMilestones
    
    static let streakMilestones: [WritingMilestone] = [
        // Streak Milestones
        WritingMilestone(
            id: "streak_1",
            name: "First Timer",
            description: "Write for one day",
            category: .streaks,
            requirement: 1,
            iconName: "1.circle.fill"
        ),
        WritingMilestone(
            id: "streak_3",
            name: "Getting Started",
            description: "Maintain a 3-day writing streak",
            category: .streaks,
            requirement: 3,
            iconName: "3.circle.fill"
        ),
        WritingMilestone(
            id: "streak_7",
            name: "Finding Rhythm",
            description: "Maintain a 7-day writing streak",
            category: .streaks,
            requirement: 7,
            iconName: "7.circle.fill"
        ),
        WritingMilestone(
            id: "streak_14",
            name: "Habit Forming",
            description: "Maintain a 14-day writing streak",
            category: .streaks,
            requirement: 14,
            iconName: "14.circle.fill"
        ),
        WritingMilestone(
            id: "streak_30",
            name: "Dedicated Writer",
            description: "Maintain a 30-day writing streak",
            category: .streaks,
            requirement: 30,
            iconName: "30.circle.fill"
        ),
        WritingMilestone(
            id: "streak_50",
            name: "Writing Warrior",
            description: "Maintain a 50-day writing streak",
            category: .streaks,
            requirement: 50,
            iconName: "50.circle.fill"
        ),
        WritingMilestone(
            id: "streak_100",
            name: "Writing Master",
            description: "Maintain a 100-day writing streak",
            category: .streaks,
            requirement: 100,
            iconName: "scribble.variable"
        ),
        WritingMilestone(
            id: "streak_365",
            name: "Writing Legend",
            description: "Maintain a 365-day writing streak",
            category: .streaks,
            requirement: 365,
            iconName: "infinity.circle.fill"
        ),
    ]
    
    static let lifetimeMilestones: [WritingMilestone] = [
        // Lifetime Milestones
        WritingMilestone(
            id: "lifetime_1",
            name: "First Words",
            description: "Complete your first writing session",
            category: .lifetime,
            requirement: 1,
            iconName: "pencil.circle.fill"
        ),
        WritingMilestone(
            id: "lifetime_10",
            name: "Budding Writer",
            description: "Complete 10 writing sessions",
            category: .lifetime,
            requirement: 10,
            iconName: "leaf.fill"
        ),
        WritingMilestone(
            id: "lifetime_25",
            name: "Consistent Creator",
            description: "Complete 25 writing sessions",
            category: .lifetime,
            requirement: 25,
            iconName: "doc.text.fill"
        ),
        WritingMilestone(
            id: "lifetime_50",
            name: "Prolific Penman",
            description: "Complete 50 writing sessions",
            category: .lifetime,
            requirement: 50,
            iconName: "book.fill"
        ),
        WritingMilestone(
            id: "lifetime_100",
            name: "Writing Maven",
            description: "Complete 100 writing sessions",
            category: .lifetime,
            requirement: 100,
            iconName: "books.vertical.fill"
        ),
        WritingMilestone(
            id: "lifetime_250",
            name: "Writing Virtuoso",
            description: "Complete 250 writing sessions",
            category: .lifetime,
            requirement: 250,
            iconName: "bookmark.circle.fill"
        ),
        WritingMilestone(
            id: "lifetime_500",
            name: "Writing Luminary",
            description: "Complete 500 writing sessions",
            category: .lifetime,
            requirement: 500,
            iconName: "star.circle.fill"
        ),
        WritingMilestone(
            id: "lifetime_1000",
            name: "Writing Icon",
            description: "Complete 1000 writing sessions",
            category: .lifetime,
            requirement: 1000,
            iconName: "crown.fill"
        )
    ]
    
    static let specialMilestones: [WritingMilestone] = [
        WritingMilestone(
            id: "early_bird",
            name: "Early Bird",
            description: "Write at least once before 9 AM",
            category: .special,
            requirement: 0,
            iconName: "sunrise.fill"
        ),
        WritingMilestone(
            id: "night_owl",
            name: "Night Owl",
            description: "Write at least once after 10 PM",
            category: .special,
            requirement: 0,
            iconName: "moon.stars.fill"
        ),
        WritingMilestone(
            id: "writing_champion",
            name: "Writing Champion",
            description: "Achieve all streak milestones",
            category: .special,
            requirement: 0,
            iconName: "trophy.fill"
        ),
        WritingMilestone(
            id: "marathon_writer",
            name: "Marathon Writer",
            description: "Complete 3 separate 7-day writing streaks",
            category: .special,
            requirement: 0,
            iconName: "figure.walk.circle.fill"
        ),
        WritingMilestone(
            id: "early_adopter",
            name: "Early Adopter",
            description: "Started writing on or before app launch",
            category: .special,
            requirement: 0,
            iconName: "clock.badge.checkmark"
        )
    ]
    
    // Helper method to get milestones by category
    static func milestones(for category: MilestoneCategory) -> [WritingMilestone] {
        switch category {
        case .streaks:
            return streakMilestones
        case .lifetime:
            return lifetimeMilestones
        case .special:
            return specialMilestones
        }
    }
    
    // Helper method to get next unachieved milestone in a category
    static func nextMilestone(in category: MilestoneCategory) async throws -> WritingMilestone? {
        let milestones = milestones(for: category)
        var unachievedMilestones: [WritingMilestone] = []
        
        // Check each milestone's achievement status
        for milestone in milestones {
            if !(try await milestone.isAchieved()) {
                unachievedMilestones.append(milestone)
            }
        }
        
        // Return the milestone with the lowest requirement
        return unachievedMilestones.min(by: { $0.requirement < $1.requirement })
    }
}

