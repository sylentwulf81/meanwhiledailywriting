import SwiftUI

struct ReminderSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    @Binding var reminderEnabled: Bool
    @Binding var reminderTimeDate: Date
    @Binding var reminderTimeString: String
    
    var body: some View {
        Section(header: Text("Daily Reminder")
            .foregroundColor(themeManager.currentTheme.title)) {
            Toggle("Enable Reminder", isOn: $reminderEnabled)
                .onChange(of: reminderEnabled) { oldValue, newValue in
                    if newValue {
                        // Check for notification permissions when enabling
                        NotificationManager.shared.checkAuthorizationStatus { authorized in
                            if !authorized {
                                NotificationManager.shared.requestAuthorization()
                            }
                        }
                    }
                    // Schedule or cancel reminders based on the toggle
                    NotificationManager.shared.scheduleDailyReminder(at: reminderTimeDate, enabled: newValue)
                }
                .foregroundColor(themeManager.currentTheme.text)
            
            if reminderEnabled {
                DatePicker(
                    "Reminder Time",
                    selection: $reminderTimeDate,
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: reminderTimeDate) { oldValue, newValue in
                    // Update the string representation
                    updateReminderTimeString()
                    // Schedule the notification
                    NotificationManager.shared.scheduleDailyReminder(at: newValue, enabled: true)
                }
                .foregroundColor(themeManager.currentTheme.text)
            }
        }
    }
    
    private func updateReminderTimeString() {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        reminderTimeString = formatter.string(from: reminderTimeDate)
    }
} 
