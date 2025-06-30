import SwiftUI

struct SettingsWritingSectionView: View {
    @Binding var reminderEnabled: Bool
    @Binding var reminderTimeDate: Date
    var dailyWritingUnlockText: String
    var dailyWritingUnlockColor: Color
    var themeManager: ThemeManager
    @State private var showInfoAlert = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Daily Writing Unlock Indicator
            Button(action: { showInfoAlert = true }) {
                HStack {
                    Text("Daily Writing Unlock:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Image(systemName: "info.circle")
                        .foregroundColor(themeManager.effectiveTheme.accent)
                        .padding(.leading, 4)
                    Spacer()
                    Text(dailyWritingUnlockText)
                        .foregroundColor(dailyWritingUnlockColor)
                        .fontWeight(.medium)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding()
            .alert("Daily Habit Writing", isPresented: $showInfoAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Daily Habit mode gives you one unique prompt per day. Once you complete your daily writing, the next prompt will unlock tomorrow. This helps you build a consistent writing habit and avoid prompt overload.")
            }
            Divider()
            Toggle("Enable Daily Reminder", isOn: $reminderEnabled)
                .tint(themeManager.effectiveTheme.accent)
                .padding()
            if reminderEnabled {
                Divider()
                DatePicker("Reminder Time", selection: $reminderTimeDate, displayedComponents: .hourAndMinute)
                    .padding()
            }
        }
        .background(themeManager.effectiveTheme.elementBackground)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        .padding(.horizontal)
    }
} 