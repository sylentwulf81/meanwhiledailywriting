//
//  meanwhileApp.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/22/25.
//

import SwiftUI
import UserNotifications
import CloudKit
import UIKit
import StoreKit

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // Request notification permissions
        UNUserNotificationCenter.current().delegate = self
        // Register notification categories/actions
        NotificationManager.shared.registerCategories()
        return true
    }
    
    // Handle notification when app is in foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    
    // Handle notification response
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        // Record notification tap for engagement tracking
        NotificationManager.shared.recordNotificationTap()
        
        let category = response.notification.request.content.categoryIdentifier
        let action = response.actionIdentifier

        // Handle actions first
        if action == "WRITE_NOW" || category == "WRITING_REMINDER" && action == UNNotificationDefaultActionIdentifier {
            NotificationCenter.default.post(name: Notification.Name("OpenCompose"), object: nil)
        } else if action == "SNOOZE_15" {
            Task { await NotificationManager.shared.snoozeDailyReminder(minutes: 15) }
        } else if action == "SNOOZE_60" {
            Task { await NotificationManager.shared.snoozeDailyReminder(minutes: 60) }
        } else if category == "REMEMBER_THIS" {
            if let entryId = response.notification.request.content.userInfo["entryId"] as? String {
                NotificationCenter.default.post(name: Notification.Name("OpenEntry"), object: nil, userInfo: ["entryId": entryId])
            }
        } else if category == "WRITING_PROMPT" || category == "WEEKLY_INACTIVITY" {
            // Default tap opens compose
            if action == UNNotificationDefaultActionIdentifier {
                NotificationCenter.default.post(name: Notification.Name("OpenCompose"), object: nil)
            }
        } else if category == "MILESTONE" {
            // Optionally route to insights later
            print("🏆 User tapped milestone notification")
        }
        
        NotificationManager.shared.clearBadgeCount()
        completionHandler()
    }
}

@main
struct meanwhileApp: App {
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var viewModel = WritingViewModel()
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00"
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) var scenePhase
    @State private var uiRefreshID = UUID()
    
    init() {
        // No async work in init
        setupTheme()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(themeManager)
                .environmentObject(viewModel)
                .environmentObject(networkMonitor) // Make network status available to all views
                .preferredColorScheme(themeManager.colorScheme)
                .onAppear {
                    // Record app open for engagement tracking
                    NotificationManager.shared.recordAppOpen()
                    
                    // Reset daily habit cache on app launch to ensure fresh state
                    UserDefaults.standard.removeObject(forKey: "hasDailyHabitEntryForToday")
                    
                    // Refresh the daily habit status in the view model
                    viewModel.refreshDailyHabitStatus()
                    
                    setupApp()
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    guard newPhase == .active else { return }
                    
                    // Reset daily habit cache when app becomes active to detect new days
                    UserDefaults.standard.removeObject(forKey: "hasDailyHabitEntryForToday")
                    
                    // Refresh the daily habit status in the view model
                    viewModel.refreshDailyHabitStatus()
                    
                    if remindersNeedUpdate() {
                        setupNotifications()
                    }
                }
        }
    }
    
    private func setupTheme() {
        // Any non-async setup work can go here
    }
    
    private func setupApp() {
        // First, check if we have local data before doing any cloud operations
        Task(priority: .high) {
            print("🚀 App initialization started")
            
            // Check if we have local entries before doing cloud operations
            let localEntryCount = viewModel.entries.count
            print("📱 Found \(localEntryCount) entries in local storage")
            
            if localEntryCount > 0 {
                print("📱 Local data exists, skipping initial cloud sync to avoid unnecessary iCloud calls")
                // Still sync habits and achievements as they're separate from entries
                do {
                    print("🔄 Syncing habits data...")
                    try await HabitsManager.forceFullSync()
                    print("✅ Habits sync completed")
                    
                    print("🏆 Syncing achievements...")
                    await AchievementsManager.shared.syncWithCloud()
                } catch {
                    print("⚠️ Habits sync error: \(error.localizedDescription)")
                }
            } else {
                print("📱 No local data found, performing full initialization...")
                // Only do full cloud sync if we have no local data
                do {
                    print("🔄 Starting initial habits sync...")
                    try await HabitsManager.forceFullSync()
                    print("✅ Initial habits sync completed")
                    
                    print("🏆 Syncing achievements...")
                    await AchievementsManager.shared.syncWithCloud()
                } catch {
                    print("⚠️ Initial habits sync error: \(error.localizedDescription)")
                }
            }
            
            // Clear notification badge
            NotificationManager.shared.clearBadgeCount()
            
            // Post notification to update UI components
            await MainActor.run {
                NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
                print("📱 Notified UI to refresh with synced data")
            }
        }
        
        // Setup prompts (lower priority background task)
        Task {
            await setupPrompts()
        }
        
        // Setup notifications if enabled (non-async work)
        Task {
            setupNotifications()
        }
    }
    
    
    // Function to determine if reminders need to be re-registered
    private func remindersNeedUpdate() -> Bool {
        let lastUpdateDate = UserDefaults.standard.object(forKey: "lastNotificationUpdate") as? Date
        
        // If never updated or changed settings, update
        if lastUpdateDate == nil || reminderEnabled {
            return true
        }
        
        // Re-register if more than 1 day has passed
        let calendar = Calendar.current
        guard let lastUpdate = lastUpdateDate,
              let daysSinceUpdate = calendar.dateComponents([.day], from: lastUpdate, to: Date()).day else {
            return true
        }
        
        return daysSinceUpdate > 0
    }
    
    // Setup daily reminder notifications
    private func setupNotifications() {
        // Clear existing notifications
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        
        guard reminderEnabled else { return }
        
        // Parse reminder time
        let components = reminderTimeString.split(separator: ":")
        guard components.count == 2,
              let hour = Int(components[0]),
              let minute = Int(components[1]) else {
            return
        }
        
        // Create notification content
        let content = UNMutableNotificationContent()
        content.title = "Writing Reminder"
        content.body = "It's time for your daily writing session!"
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WRITING_REMINDER"
        
        // Schedule notification at selected time
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "dailyWritingReminder", content: content, trigger: trigger)
        
        // Add notification to center
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling notification: \(error.localizedDescription)")
            } else {
                // Save update timestamp
                UserDefaults.standard.set(Date(), forKey: "lastNotificationUpdate")
            }
        }
    }
    
    // Placeholder for setupPrompts async function
    private func setupPrompts() async {
        // Restore prompt cache from iCloud if available
        await PromptManager.shared.restorePromptCacheFromCloud()
        
        // Check if we need to sync current prompt cache to iCloud
        await PromptManager.shared.checkAndSyncPromptCache()
    }
}

