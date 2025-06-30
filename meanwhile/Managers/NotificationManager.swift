import UserNotifications
import UIKit

class NotificationManager {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()
    
    private init() {
        // Request notification permissions when initialized
        Task {
            _ = try? await requestNotificationPermissions()
        }
    }
    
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
} 