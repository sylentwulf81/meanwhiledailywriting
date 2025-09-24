import SwiftUI

struct NotificationTestView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        List {
            Section("Test Notifications") {
                Button("Test Weekly Inactivity") {
                    testWeeklyInactivityNotification()
                }
                .foregroundColor(themeManager.effectiveTheme.accent)
                
                Button("Test Remember This") {
                    testRememberThisNotification()
                }
                .foregroundColor(themeManager.effectiveTheme.accent)
                
                Button("Test Writing Prompt") {
                    testWritingPromptNotification()
                }
                .foregroundColor(themeManager.effectiveTheme.accent)
                
                Button("Test Milestone") {
                    testMilestoneNotification()
                }
                .foregroundColor(themeManager.effectiveTheme.accent)
            }
            .listRowBackground(themeManager.effectiveTheme.elementBackground)
            
            Section("Engagement Stats") {
                let stats = NotificationManager.shared.getEngagementStats()
                
                HStack {
                    Text("Consecutive Days")
                    Spacer()
                    Text("\(stats.consecutiveDays)")
                        .foregroundColor(themeManager.effectiveTheme.accent)
                }
                
                HStack {
                    Text("Total Writing Days")
                    Spacer()
                    Text("\(stats.totalDays)")
                        .foregroundColor(themeManager.effectiveTheme.accent)
                }
                
                if let lastOpen = stats.lastOpen {
                    HStack {
                        Text("Last App Open")
                        Spacer()
                        Text(lastOpen, style: .relative)
                            .foregroundColor(themeManager.effectiveTheme.accent)
                    }
                }
                
                HStack {
                    Text("Notifications Disabled")
                    Spacer()
                    Text(NotificationManager.shared.isNotificationsDisabled() ? "Yes" : "No")
                        .foregroundColor(NotificationManager.shared.isNotificationsDisabled() ? .orange : .green)
                }
            }
            .listRowBackground(themeManager.effectiveTheme.elementBackground)
            
            Section("Reset Data") {
                Button("Reset Engagement Stats") {
                    resetEngagementStats()
                }
                .foregroundColor(.red)
                
                Button("Clear All Notifications") {
                    NotificationManager.shared.clearNotifications()
                    alertMessage = "All notifications cleared"
                    showingAlert = true
                }
                .foregroundColor(.red)
            }
            .listRowBackground(themeManager.effectiveTheme.elementBackground)
        }
        .navigationTitle("Notification Tests")
        .alert("Test Result", isPresented: $showingAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }
    
    private func testWeeklyInactivityNotification() {
        // Simulate app not being opened for a week
        let oneWeekAgo = Calendar.current.date(byAdding: .day, value: -8, to: Date()) ?? Date()
        UserDefaults.standard.set(oneWeekAgo, forKey: "lastAppOpenDate")
        
        // Clear any existing weekly notification
        UserDefaults.standard.removeObject(forKey: "lastWeeklyInactivityNotification")
        
        Task {
            await NotificationManager.shared.scheduleEngagementNotifications()
            await MainActor.run {
                alertMessage = "Weekly inactivity notification scheduled for tomorrow at 10 AM"
                showingAlert = true
            }
        }
    }
    
    private func testRememberThisNotification() {
        // Clear any existing remember this notification
        UserDefaults.standard.removeObject(forKey: "lastRememberThisNotificationDate")
        
        Task {
            await NotificationManager.shared.scheduleEngagementNotifications()
            await MainActor.run {
                alertMessage = "'Remember This' notification scheduled for tomorrow between 2-4 PM"
                showingAlert = true
            }
        }
    }
    
    private func testWritingPromptNotification() {
        // Clear any existing writing prompt notification
        UserDefaults.standard.removeObject(forKey: "lastWritingPromptNotification")
        
        Task {
            await NotificationManager.shared.scheduleEngagementNotifications()
            await MainActor.run {
                alertMessage = "Writing prompt notification scheduled for tomorrow between 3-6 PM"
                showingAlert = true
            }
        }
    }
    
    private func testMilestoneNotification() {
        // Set a milestone streak
        UserDefaults.standard.set(7, forKey: "consecutiveDaysWriting")
        
        Task {
            await NotificationManager.shared.scheduleEngagementNotifications()
            await MainActor.run {
                alertMessage = "Milestone notification scheduled for tomorrow at 9 AM"
                showingAlert = true
            }
        }
    }
    
    private func resetEngagementStats() {
        UserDefaults.standard.removeObject(forKey: "consecutiveDaysWriting")
        UserDefaults.standard.removeObject(forKey: "totalWritingDays")
        UserDefaults.standard.removeObject(forKey: "lastAppOpenDate")
        UserDefaults.standard.removeObject(forKey: "lastNotificationTapDate")
        UserDefaults.standard.removeObject(forKey: "notificationEngagementDisabled")
        UserDefaults.standard.removeObject(forKey: "lastWriteDate")
        
        alertMessage = "Engagement stats reset"
        showingAlert = true
    }
}

#Preview {
    NavigationView {
        NotificationTestView()
            .environmentObject(ThemeManager.shared)
    }
} 