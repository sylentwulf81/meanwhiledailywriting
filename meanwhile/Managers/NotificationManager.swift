import UserNotifications
import UIKit

class NotificationManager {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()
    
    // UserDefaults keys for tracking
    private let lastAppOpenKey = "lastAppOpenDate"
    private let lastNotificationTapKey = "lastNotificationTapDate"
    private let notificationEngagementDisabledKey = "notificationEngagementDisabled"
    private let lastRememberThisNotificationKey = "lastRememberThisNotificationDate"
    private let consecutiveDaysKey = "consecutiveDaysWriting"
    private let totalWritingDaysKey = "totalWritingDays"
    private let lastMissedYesterdayNudgeKey = "lastMissedYesterdayNudgeDate"
    
    private init() {
        // Request notification permissions when initialized
        Task {
            _ = try? await requestNotificationPermissions()
        }
    }
    
    // MARK: - App Lifecycle Tracking
    
    func recordAppOpen() {
        let now = Date()
        UserDefaults.standard.set(now, forKey: lastAppOpenKey)
        
        // Clear badge count on app open
        clearBadgeCount()
        
        // Schedule engagement notifications if they're not disabled
        if !UserDefaults.standard.bool(forKey: notificationEngagementDisabledKey) {
            scheduleEngagementNotifications()
        }
        
        // Update consecutive days if user wrote today (async)
        Task {
            await updateWritingStreak()
        }
    }
    
    func recordNotificationTap() {
        UserDefaults.standard.set(Date(), forKey: lastNotificationTapKey)
    }
    
    private func updateWritingStreak() async {
        let calendar = Calendar.current
        let today = Date()
        
        // Check if user wrote today
        let hasTodayEntry = await EntryStore.shared.hasDailyHabitEntryForToday()
        
        if hasTodayEntry {
            let currentStreak = UserDefaults.standard.integer(forKey: consecutiveDaysKey)
            let lastWriteDate = UserDefaults.standard.object(forKey: "lastWriteDate") as? Date
            
            if let lastWrite = lastWriteDate {
                let daysSinceLastWrite = calendar.dateComponents([.day], from: lastWrite, to: today).day ?? 0
                
                if daysSinceLastWrite == 1 {
                    // Consecutive day
                    UserDefaults.standard.set(currentStreak + 1, forKey: consecutiveDaysKey)
                } else if daysSinceLastWrite > 1 {
                    // Streak broken, reset to 1
                    UserDefaults.standard.set(1, forKey: consecutiveDaysKey)
                }
                // If daysSinceLastWrite == 0, it's the same day, don't change streak
            } else {
                // First time writing
                UserDefaults.standard.set(1, forKey: consecutiveDaysKey)
            }
            
            UserDefaults.standard.set(today, forKey: "lastWriteDate")
            
            // Update total writing days
            let totalDays = UserDefaults.standard.integer(forKey: totalWritingDaysKey)
            UserDefaults.standard.set(totalDays + 1, forKey: totalWritingDaysKey)
        }
    }
    
    // MARK: - Engagement Notifications
    
    func scheduleEngagementNotifications() {
        Task {
            // Check if notifications are disabled due to lack of engagement
            if shouldDisableNotifications() {
                disableNotifications()
                return
            }
            
            // Ensure categories are registered before scheduling
            registerCategories()

            // Schedule weekly inactivity notification
            await scheduleWeeklyInactivityNotification()
            
            // Schedule "remember this" notification
            await scheduleRememberThisNotification()
            
            // Schedule a nudge if the user missed yesterday after a streak
            await scheduleMissedYesterdayNudge()

            // Schedule motivational notifications based on user behavior
            await scheduleMotivationalNotifications()
        }
    }
    
    private func shouldDisableNotifications() -> Bool {
        guard let lastTap = UserDefaults.standard.object(forKey: lastNotificationTapKey) as? Date else {
            return false // No notification taps recorded yet
        }
        
        let calendar = Calendar.current
        let daysSinceLastTap = calendar.dateComponents([.day], from: lastTap, to: Date()).day ?? 0
        
        return daysSinceLastTap >= 14 // 2 weeks
    }
    
    private func disableNotifications() {
        UserDefaults.standard.set(true, forKey: notificationEngagementDisabledKey)
        clearNotifications()
        print("🔕 Notifications disabled due to lack of engagement")
    }
    
    // Register interactive categories and actions
    func registerCategories() {
        let writeNow = UNNotificationAction(
            identifier: "WRITE_NOW",
            title: "Write Now",
            options: [.foreground]
        )
        let snooze15 = UNNotificationAction(
            identifier: "SNOOZE_15",
            title: "Snooze 15 min",
            options: []
        )
        let snooze60 = UNNotificationAction(
            identifier: "SNOOZE_60",
            title: "Snooze 1 hour",
            options: []
        )
        let openEntry = UNNotificationAction(
            identifier: "VIEW_ENTRY",
            title: "Open",
            options: [.foreground]
        )

        let reminderCategory = UNNotificationCategory(
            identifier: "WRITING_REMINDER",
            actions: [writeNow, snooze15, snooze60],
            intentIdentifiers: [],
            options: []
        )
        let promptCategory = UNNotificationCategory(
            identifier: "WRITING_PROMPT",
            actions: [writeNow, snooze15, snooze60],
            intentIdentifiers: [],
            options: []
        )
        let rememberCategory = UNNotificationCategory(
            identifier: "REMEMBER_THIS",
            actions: [openEntry],
            intentIdentifiers: [],
            options: []
        )
        let weeklyCategory = UNNotificationCategory(
            identifier: "WEEKLY_INACTIVITY",
            actions: [writeNow],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([reminderCategory, promptCategory, rememberCategory, weeklyCategory])
    }

    private func scheduleWeeklyInactivityNotification() async {
        guard let lastOpen = UserDefaults.standard.object(forKey: lastAppOpenKey) as? Date else {
            return
        }
        
        let calendar = Calendar.current
        let daysSinceLastOpen = calendar.dateComponents([.day], from: lastOpen, to: Date()).day ?? 0
        
        // Only schedule if it's been 7+ days and we haven't already scheduled one
        guard daysSinceLastOpen >= 7 else { return }
        
        // Check if we already sent a weekly notification recently
        if let lastWeeklyNotification = UserDefaults.standard.object(forKey: "lastWeeklyInactivityNotification") as? Date {
            let daysSinceLastNotification = calendar.dateComponents([.day], from: lastWeeklyNotification, to: Date()).day ?? 0
            if daysSinceLastNotification < 7 { return }
        }
        
        let content = UNMutableNotificationContent()
        content.title = "Missing Your Writing?"
        content.body = "It's been a week since you last opened Meanwhile. Ready to capture some thoughts?"
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WEEKLY_INACTIVITY"
        
        // Schedule for tomorrow at 10 AM
        var dateComponents = DateComponents()
        dateComponents.hour = 10
        dateComponents.minute = 0
        
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let tomorrowComponents = calendar.dateComponents([.year, .month, .day], from: tomorrow)
        dateComponents.year = tomorrowComponents.year
        dateComponents.month = tomorrowComponents.month
        dateComponents.day = tomorrowComponents.day
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: "weeklyInactivity",
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            UserDefaults.standard.set(Date(), forKey: "lastWeeklyInactivityNotification")
            print("📅 Scheduled weekly inactivity notification")
        } catch {
            print("❌ Error scheduling weekly inactivity notification: \(error)")
        }
    }
    
    private func scheduleRememberThisNotification() async {
        // Get entries from a week or more ago
        let entries = await EntryStore.shared.entries
        let calendar = Calendar.current
        let oneWeekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        
        let oldEntries = entries.filter { $0.date < oneWeekAgo && !$0.content.isEmpty }
        
        guard !oldEntries.isEmpty else { return }
        
        // Check if we already sent a "remember this" notification recently
        if let lastRememberThis = UserDefaults.standard.object(forKey: lastRememberThisNotificationKey) as? Date {
            let daysSinceLastNotification = calendar.dateComponents([.day], from: lastRememberThis, to: Date()).day ?? 0
            if daysSinceLastNotification < 3 { return } // Wait at least 3 days between "remember this" notifications
        }
        
        // Select a random entry
        let randomEntry = oldEntries.randomElement()!
        
        // Create a snippet (first 100 characters or first sentence)
        let snippet = createSnippet(from: randomEntry.content)
        
        let content = UNMutableNotificationContent()
        content.title = "Remember This?"
        content.body = snippet
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "REMEMBER_THIS"
        content.userInfo = ["entryId": randomEntry.id.uuidString]
        
        // Schedule for a random time between 2-4 PM tomorrow
        var dateComponents = DateComponents()
        dateComponents.hour = Int.random(in: 14...16) // 2-4 PM
        dateComponents.minute = Int.random(in: 0...59)
        
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let tomorrowComponents = calendar.dateComponents([.year, .month, .day], from: tomorrow)
        dateComponents.year = tomorrowComponents.year
        dateComponents.month = tomorrowComponents.month
        dateComponents.day = tomorrowComponents.day
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: "rememberThis",
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            UserDefaults.standard.set(Date(), forKey: lastRememberThisNotificationKey)
            print("📅 Scheduled 'remember this' notification")
        } catch {
            print("❌ Error scheduling 'remember this' notification: \(error)")
        }
    }
    
    private func scheduleMotivationalNotifications() async {
        let consecutiveDays = UserDefaults.standard.integer(forKey: consecutiveDaysKey)
        let totalDays = UserDefaults.standard.integer(forKey: totalWritingDaysKey)
        
        // Schedule milestone notifications
        if consecutiveDays == 7 || consecutiveDays == 30 || consecutiveDays == 100 {
            await scheduleMilestoneNotification(consecutiveDays: consecutiveDays, type: "streak")
        }
        
        if totalDays == 50 || totalDays == 100 || totalDays == 365 {
            await scheduleMilestoneNotification(consecutiveDays: totalDays, type: "total")
        }
        
        // Schedule encouragement for new users
        if totalDays <= 7 {
            await scheduleNewUserEncouragement()
        }
        
        // Schedule writing prompts for variety
        await scheduleWritingPromptNotification()
    }
    
    private func scheduleMilestoneNotification(consecutiveDays: Int, type: String) async {
        let content = UNMutableNotificationContent()
        
        if type == "streak" {
            content.title = "🔥 Amazing Streak!"
            content.body = "You've been writing for \(consecutiveDays) consecutive days. Keep up the incredible work!"
        } else {
            content.title = "📚 Writing Milestone!"
            content.body = "You've written on \(consecutiveDays) different days. Your dedication is inspiring!"
        }
        
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "MILESTONE"
        
        // Schedule for tomorrow at 9 AM
        var dateComponents = DateComponents()
        dateComponents.hour = 9
        dateComponents.minute = 0
        
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let tomorrowComponents = calendar.dateComponents([.year, .month, .day], from: tomorrow)
        dateComponents.year = tomorrowComponents.year
        dateComponents.month = tomorrowComponents.month
        dateComponents.day = tomorrowComponents.day
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: "milestone_\(type)_\(consecutiveDays)",
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            print("📅 Scheduled milestone notification")
        } catch {
            print("❌ Error scheduling milestone notification: \(error)")
        }
    }
    
    private func scheduleNewUserEncouragement() async {
        let content = UNMutableNotificationContent()
        content.title = "Welcome to Meanwhile!"
        content.body = "Start your writing journey today. Every great story begins with a single word."
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "NEW_USER"
        
        // Schedule for tomorrow at 11 AM
        var dateComponents = DateComponents()
        dateComponents.hour = 11
        dateComponents.minute = 0
        
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let tomorrowComponents = calendar.dateComponents([.year, .month, .day], from: tomorrow)
        dateComponents.year = tomorrowComponents.year
        dateComponents.month = tomorrowComponents.month
        dateComponents.day = tomorrowComponents.day
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: "newUserEncouragement",
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            print("📅 Scheduled new user encouragement")
        } catch {
            print("❌ Error scheduling new user encouragement: \(error)")
        }
    }
    
    private func scheduleWritingPromptNotification() async {
        // Check if we already sent a writing prompt recently
        if let lastPromptNotification = UserDefaults.standard.object(forKey: "lastWritingPromptNotification") as? Date {
            let calendar = Calendar.current
            let daysSinceLastPrompt = calendar.dateComponents([.day], from: lastPromptNotification, to: Date()).day ?? 0
            if daysSinceLastPrompt < 5 { return } // Wait at least 5 days between writing prompts
        }
        
        let prompts = [
            ("Try Storyteller Mode", "Switch to Storyteller mode and create a short story with a twist ending."),
            ("Freewrite Challenge", "Open Freewrite mode and write for exactly 10 minutes without stopping."),
            ("Memory Lane", "Write about a vivid memory from your childhood that shaped who you are today."),
            ("Character Study", "Create a character profile for someone you've observed recently."),
            ("Dialogue Practice", "Write a conversation between two people with opposing viewpoints."),
            ("Setting Description", "Describe a place that makes you feel completely at peace."),
            ("Emotion Exploration", "Write about a time you felt completely overwhelmed, then how you overcame it."),
            ("Future Self", "Write a letter to yourself from 10 years in the future.")
        ]
        
        let randomPrompt = prompts.randomElement()!
        
        let content = UNMutableNotificationContent()
        content.title = randomPrompt.0
        content.body = randomPrompt.1
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_PROMPT"
        
        // Schedule for a random time between 3-6 PM tomorrow
        var dateComponents = DateComponents()
        dateComponents.hour = Int.random(in: 15...18) // 3-6 PM
        dateComponents.minute = Int.random(in: 0...59)
        
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let tomorrowComponents = calendar.dateComponents([.year, .month, .day], from: tomorrow)
        dateComponents.year = tomorrowComponents.year
        dateComponents.month = tomorrowComponents.month
        dateComponents.day = tomorrowComponents.day
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: "writingPrompt",
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            UserDefaults.standard.set(Date(), forKey: "lastWritingPromptNotification")
            print("📅 Scheduled writing prompt notification")
        } catch {
            print("❌ Error scheduling writing prompt notification: \(error)")
        }
    }

    // Nudge users who missed yesterday after having some momentum
    private func scheduleMissedYesterdayNudge() async {
        let defaults = UserDefaults.standard
        let calendar = Calendar.current

        // Avoid repeating this nudge too frequently
        if let last = defaults.object(forKey: lastMissedYesterdayNudgeKey) as? Date {
            let days = calendar.dateComponents([.day], from: last, to: Date()).day ?? 0
            if days < 3 { return }
        }

        // If user wrote two days ago (missed yesterday) and not yet today, schedule a gentle nudge
        guard let lastWrite = defaults.object(forKey: "lastWriteDate") as? Date else { return }
        let daysSinceLastWrite = calendar.dateComponents([.day], from: lastWrite, to: Date()).day ?? 0
        guard daysSinceLastWrite == 2 else { return }

        // Build content
        let content = UNMutableNotificationContent()
        content.title = "Missed Yesterday?"
        content.body = "Pick up where you left off. A few words today keeps your momentum going."
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_REMINDER"

        // Target today at 11:00 AM local time; if that has passed, fire in ~30 minutes
        var dateComponents = DateComponents()
        dateComponents.hour = 11
        dateComponents.minute = 0
        let today = Date()
        let todayComps = calendar.dateComponents([.year, .month, .day], from: today)
        dateComponents.year = todayComps.year
        dateComponents.month = todayComps.month
        dateComponents.day = todayComps.day

        let targetDate = calendar.date(from: dateComponents) ?? today
        let trigger: UNNotificationTrigger
        if targetDate > today {
            trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        } else {
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: 30 * 60, repeats: false)
        }

        let request = UNNotificationRequest(
            identifier: "missedYesterdayNudge",
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            defaults.set(Date(), forKey: lastMissedYesterdayNudgeKey)
            print("📅 Scheduled missed-yesterday nudge")
        } catch {
            print("❌ Error scheduling missed-yesterday nudge: \(error)")
        }
    }

    // One-off snoozed reminder without canceling the repeating daily reminder
    func snoozeDailyReminder(minutes: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "Snoozed Writing Reminder"
        content.body = "Ready to write?"
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_REMINDER"

        let timeInterval = TimeInterval(max(1, minutes) * 60)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
        let request = UNNotificationRequest(
            identifier: "dailyReminderSnoozed",
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            print("⏰ Scheduled snoozed reminder for \(minutes) minutes")
        } catch {
            print("❌ Error scheduling snoozed reminder: \(error)")
        }
    }
    
    private func createSnippet(from content: String) -> String {
        let maxLength = 100
        let sentences = content.components(separatedBy: [".", "!", "?"])
        
        if let firstSentence = sentences.first?.trimmingCharacters(in: .whitespacesAndNewlines),
           !firstSentence.isEmpty {
            if firstSentence.count <= maxLength {
                return firstSentence
            } else {
                return String(firstSentence.prefix(maxLength)) + "..."
            }
        }
        
        // Fallback to first 100 characters
        if content.count <= maxLength {
            return content
        } else {
            return String(content.prefix(maxLength)) + "..."
        }
    }
    
    // MARK: - Original Methods (Enhanced)
    
    private func requestNotificationPermissions() async throws -> Bool {
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        
        // If permissions were granted, automatically enable daily reminders
        if granted {
            await MainActor.run {
                UserDefaults.standard.set(true, forKey: "reminderEnabled")
                print("✅ Notification permissions granted - daily reminders enabled by default")
            }
        }
        
        return granted
    }
    
    func clearNotifications() {
        // Remove all delivered notifications
        center.removeAllDeliveredNotifications()
        // Remove all pending notifications
        center.removeAllPendingNotificationRequests()
        // Clear the badge count using the new API
        Task {
            try? await center.setBadgeCount(0)
        }
    }
    
    func clearBadgeCount() {
        Task {
            try? await center.setBadgeCount(0)
        }
    }
    
    func cancelNotification(withIdentifier identifier: String) async {
        // Cancel specific notification by identifier
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }
    
    func scheduleReminderNotification(at time: Date) async {
        let content = UNMutableNotificationContent()
        content.title = "Time to Write"
        content.body = "Take a moment to reflect and write about your day."
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_REMINDER"
        
        // Extract hour and minute components
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: time)
        let minute = calendar.component(.minute, from: time)
        
        // Create date components for daily trigger
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        
        // Create the trigger
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        
        // Cancel any existing notifications first
        await cancelNotification(withIdentifier: "dailyReminder")
        
        // Create the request
        let request = UNNotificationRequest(
            identifier: "dailyReminder",
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            print("✅ Daily reminder scheduled for \(hour):\(minute)")
            if let nextTrigger = (trigger as UNCalendarNotificationTrigger).nextTriggerDate() {
                print("📅 Next notification will fire at: \(nextTrigger)")
            }
        } catch {
            print("❌ Error scheduling notification: \(error)")
        }
    }
    
    func checkAuthorizationStatus(completion: @escaping (Bool) -> Void) {
        center.getNotificationSettings { settings in
            let isAuthorized = settings.authorizationStatus == .authorized
            DispatchQueue.main.async {
                completion(isAuthorized)
            }
        }
    }
    
    func requestAuthorization() {
        Task {
            do {
                _ = try await requestNotificationPermissions()
            } catch {
                print("❌ Error requesting notification permissions: \(error)")
            }
        }
    }
    
    func scheduleDailyReminder(at time: Date, enabled: Bool) {
        Task {
            if enabled {
                await scheduleReminderNotification(at: time)
            } else {
                await cancelNotification(withIdentifier: "dailyReminder")
            }
        }
    }
    
    // MARK: - Public Methods for Engagement
    
    func enableNotifications() {
        UserDefaults.standard.set(false, forKey: notificationEngagementDisabledKey)
        scheduleEngagementNotifications()
        print("🔔 Notifications re-enabled")
    }
    
    func getEngagementStats() -> (consecutiveDays: Int, totalDays: Int, lastOpen: Date?) {
        let consecutiveDays = UserDefaults.standard.integer(forKey: consecutiveDaysKey)
        let totalDays = UserDefaults.standard.integer(forKey: totalWritingDaysKey)
        let lastOpen = UserDefaults.standard.object(forKey: lastAppOpenKey) as? Date
        
        return (consecutiveDays, totalDays, lastOpen)
    }
    
    func isNotificationsDisabled() -> Bool {
        return UserDefaults.standard.bool(forKey: notificationEngagementDisabledKey)
    }

    // MARK: - Development & Testing Helpers

    /// Immediately fires a writing reminder notification (3s)
    func triggerImmediateReminderNow() async {
        registerCategories()
        let content = UNMutableNotificationContent()
        content.title = "Test: Writing Reminder"
        content.body = "This is a test reminder."
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_REMINDER"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: "testImmediateReminder", content: content, trigger: trigger)
        do { try await center.add(request) } catch { print("❌ Test immediate reminder error: \(error)") }
    }

    /// Immediately fires a writing prompt notification (3s)
    func triggerWritingPromptNow() async {
        registerCategories()
        let content = UNMutableNotificationContent()
        content.title = "Test: Try Storyteller Mode"
        content.body = "Create a short story with a twist ending."
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_PROMPT"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: "testPromptNow", content: content, trigger: trigger)
        do { try await center.add(request) } catch { print("❌ Test prompt error: \(error)") }
    }

    /// Immediately fires a "Remember This" with a recent entry if possible (3s)
    func triggerRememberThisNow() async {
        registerCategories()
        let entries = await EntryStore.shared.entries
        let entry = entries.first ?? WritingEntry(prompt: "Test Prompt", content: "This is a test entry snippet to demonstrate deep-link.")
        let snippet = createSnippet(from: entry.content)

        let content = UNMutableNotificationContent()
        content.title = "Test: Remember This?"
        content.body = snippet
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "REMEMBER_THIS"
        content.userInfo = ["entryId": entry.id.uuidString]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: "testRememberThis", content: content, trigger: trigger)
        do { try await center.add(request) } catch { print("❌ Test remember this error: \(error)") }
    }

    /// Immediately fires a missed-yesterday nudge (3s)
    func triggerMissedYesterdayNudgeNow() async {
        registerCategories()
        let content = UNMutableNotificationContent()
        content.title = "Test: Missed Yesterday?"
        content.body = "Pick up where you left off."
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_REMINDER"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: "testMissedYesterday", content: content, trigger: trigger)
        do { try await center.add(request) } catch { print("❌ Test missed-yesterday error: \(error)") }
    }

    /// Reset notification engagement state and clear pending notifications
    func resetEngagementState() async {
        let defaults = UserDefaults.standard
        [lastAppOpenKey,
         lastNotificationTapKey,
         notificationEngagementDisabledKey,
         lastRememberThisNotificationKey,
         consecutiveDaysKey,
         totalWritingDaysKey,
         lastMissedYesterdayNudgeKey,
         "hasDailyHabitEntryForToday",
         "lastNotificationUpdate"
        ].forEach { defaults.removeObject(forKey: $0) }

        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
            c.resume()
        }
        await clearBadgeCount()
        print("🧹 Reset engagement state and cleared notifications")
    }
} 
