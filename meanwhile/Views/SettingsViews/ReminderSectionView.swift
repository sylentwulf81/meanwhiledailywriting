import SwiftUI

struct ReminderSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    @Binding var reminderEnabled: Bool
    @Binding var reminderTimeDate: Date
    @Binding var reminderTimeString: String
    
    var body: some View {
        Section {
            VStack {
                Toggle("Enable Daily Reminder", isOn: $reminderEnabled)
                    .tint(themeManager.effectiveTheme.accent)
                
                if reminderEnabled {
                    Divider()
                    DatePicker(
                        "Reminder Time",
                        selection: $reminderTimeDate,
                        displayedComponents: .hourAndMinute
                    )
                }
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        } header: {
            HStack {
                Spacer()
                Text("Reminder")
                    .font(.headline)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 12)
                    .background(themeManager.effectiveTheme.elementBackground)
                    .clipShape(Capsule())
                    .foregroundColor(themeManager.effectiveTheme.title)
                Spacer()
            }
            .padding(.bottom, 8)
        }
        .foregroundColor(themeManager.effectiveTheme.text)
    }
    
    private func updateReminderTimeString() {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        reminderTimeString = formatter.string(from: reminderTimeDate)
    }
} 
