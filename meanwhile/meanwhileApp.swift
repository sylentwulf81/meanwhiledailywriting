//
//  meanwhileApp.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/22/25.
//

import SwiftUI
import UserNotifications
import CloudKit

/*
 Apple "strongly recommends" (read: requires) Apps to explicitly prompt the user for notification
 permissions before allowing notifications. Apple guidelines also suggest allowing the user to toggle
 notifications at the app level along with the built-in, system-level toggles.
 */

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // Request notification permissions
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    // Handle notification when app is in foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    
    // Handle notification response
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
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
                // .id(uiRefreshID) // Remove ID modifier
                .environmentObject(themeManager)
                .environmentObject(viewModel)
                .environmentObject(networkMonitor) // Make network status available to all views
                .preferredColorScheme(themeManager.colorScheme)
                .onAppear {
                    setupApp()
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    guard newPhase == .active else { return }
                    
                    if remindersNeedUpdate() {
                        setupNotifications()
                    }
                }
                /* Remove .onReceive listener
                .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AppNeedsFullRefresh")).receive(on: RunLoop.main)) { _ in // Ensure execution on main thread
                    // Force full UI refresh by changing the ID
                    uiRefreshID = UUID()
                }*/
        }
    }
    
    private func setupTheme() {
        // Any non-async setup work can go here
    }
    
    private func setupApp() {
        // First, sync habits data as it's the foundation of the app
        // Use a high priority task to ensure it gets processed quickly
        Task(priority: .high) {
            print("🚀 App initialization started")
            
            do {
                print("🔄 Starting initial habits sync...")
                // Force a habits sync first
                try await HabitsManager.forceFullSync()
                print("✅ Initial habits sync completed")
                
                // Then sync achievements
                print("🏆 Syncing achievements...")
                await AchievementsManager.shared.syncWithCloud()
                
                // Clear notification badge
                NotificationManager.shared.clearBadgeCount()
                
                // Post notification to update UI components
                await MainActor.run {
                    NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
                    print("📱 Notified UI to refresh with synced data")
                }
            } catch {
                print("⚠️ Initial habits sync error: \(error.localizedDescription)")
            }
        }
        
        // Setup prompts (lower priority background task)
        Task {
            await setupPrompts()
        }
        
        // Setup notifications if enabled (non-async work)
        setupNotifications()
    }
    
    private func setupPrompts() async {
        // Preload prompts for all genres to avoid delays when writing view opens
        print("🔄 Preloading prompts...")
        for genre in PromptGenre.allCases {
            do {
                _ = try await PromptManager.shared.getPromptWithSource(for: genre)
                print("✅ Preloaded prompt for genre: \(genre.rawValue)")
            } catch {
                print("⚠️ Failed to preload prompt for genre: \(genre.rawValue)")
            }
        }
        print("✅ Prompt preloading completed")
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
}


