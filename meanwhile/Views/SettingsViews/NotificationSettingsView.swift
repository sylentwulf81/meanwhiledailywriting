import SwiftUI

struct NotificationSettingsView: View {
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00"
    @State private var selectedTime = Date()
    @State private var engagementStats: (consecutiveDays: Int, totalDays: Int, lastOpen: Date?) = (0, 0, nil)
    @State private var notificationsDisabled = false
    
    var body: some View {
        List {
            Section("Daily Reminders") {
                Toggle("Enable Daily Reminders", isOn: $reminderEnabled)
                    .onChange(of: reminderEnabled) { _, newValue in
                        if newValue {
                            NotificationManager.shared.scheduleDailyReminder(at: selectedTime, enabled: true)
                        } else {
                            NotificationManager.shared.scheduleDailyReminder(at: selectedTime, enabled: false)
                        }
                    }
                
                if reminderEnabled {
                    DatePicker("Reminder Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                        .onChange(of: selectedTime) { _, newValue in
                            NotificationManager.shared.scheduleDailyReminder(at: newValue, enabled: true)
                        }
                }
            }
            
            Section("Engagement Notifications") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Smart Notifications")
                        .font(.headline)
                    
                    Text("Meanwhile will send you thoughtful notifications to help you stay engaged with your writing practice.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if notificationsDisabled {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "bell.slash")
                                .foregroundColor(.orange)
                            Text("Notifications Paused")
                                .font(.headline)
                        }
                        
                        Text("Notifications have been paused because you haven't interacted with them recently. Tap below to re-enable.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Button("Re-enable Notifications") {
                            NotificationManager.shared.enableNotifications()
                            loadEngagementStats()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                    .padding(.vertical, 4)
                }
            }
            
            Section("Your Writing Stats") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("\(engagementStats.consecutiveDays)")
                                .font(.title2)
                                .fontWeight(.bold)
                            Text("Consecutive Days")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing) {
                            Text("\(engagementStats.totalDays)")
                                .font(.title2)
                                .fontWeight(.bold)
                            Text("Total Writing Days")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if let lastOpen = engagementStats.lastOpen {
                        HStack {
                            Image(systemName: "clock")
                                .foregroundColor(.secondary)
                            Text("Last opened: \(lastOpen, style: .relative) ago")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            
            Section("Notification Types") {
                VStack(alignment: .leading, spacing: 8) {
                    NotificationTypeRow(
                        icon: "calendar.badge.clock",
                        title: "Weekly Check-in",
                        description: "Gentle reminder if you haven't opened the app in a week"
                    )
                    
                    NotificationTypeRow(
                        icon: "brain.head.profile",
                        title: "Remember This",
                        description: "Shows snippets of your writing from the past"
                    )
                    
                    NotificationTypeRow(
                        icon: "trophy",
                        title: "Milestone Celebrations",
                        description: "Celebrates your writing achievements and streaks"
                    )
                    
                    NotificationTypeRow(
                        icon: "hand.wave",
                        title: "New User Welcome",
                        description: "Encouragement for new writers"
                    )
                    
                    NotificationTypeRow(
                        icon: "pencil.and.outline",
                        title: "Writing Prompts",
                        description: "Creative challenges and writing ideas"
                    )
                }
            }
            
            Section("Privacy") {
                Text("Meanwhile respects your privacy. All engagement data is stored locally on your device and is never shared with third parties.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Notifications")
        .onAppear {
            loadEngagementStats()
        }
    }
    
    private func loadEngagementStats() {
        engagementStats = NotificationManager.shared.getEngagementStats()
        notificationsDisabled = NotificationManager.shared.isNotificationsDisabled()
    }
}

struct NotificationTypeRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationView {
        NotificationSettingsView()
    }
} 