import SwiftUI

extension Bundle {
    var isDebugBuild: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
}

#if DEBUG
enum TestDestination: Hashable {
    case promptGeneration
    case cachedPrompts
    case safeArea
}
#endif

struct SettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    // Writing settings
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00"
    @State private var reminderTimeDate: Date = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: UserDefaults.standard.string(forKey: "reminderTime") ?? "19:00") ?? Date()
    }()
    
    // iCloud settings
    @State private var isBackingUp = false
    @State private var isRestoring = false
    @State private var showCloudWarning = false
    @State private var showBackupSuccess = false
    @State private var showRestoreError = false
    @State private var backupSuccessMessage = ""
    @State private var restoreErrorMessage = ""
    
    // Alerts
    @State private var showAppleIntelligenceAlert = false
    @State private var showOnboardingResetAlert = false

    var body: some View {
        ZStack {
            themeManager.effectiveTheme.background.ignoresSafeArea()
            Form {
                // Writing Section
                Section {
                    // Daily Writing Unlock
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(themeManager.effectiveTheme.accent)
                        Text("Daily Writing Unlock:")
                            .foregroundColor(themeManager.effectiveTheme.text)
                        Spacer()
                        Text(dailyWritingUnlockText)
                            .foregroundColor(dailyWritingUnlockColor)
                            .fontWeight(.medium)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        showAppleIntelligenceAlert = true
                    }
                    
                    // Reminder Toggle
                    Toggle("Enable Daily Reminder", isOn: $reminderEnabled)
                        .tint(themeManager.effectiveTheme.accent)
                    
                    // Reminder Time Picker
                    if reminderEnabled {
                        DatePicker("Reminder Time", selection: $reminderTimeDate, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Writing")
                } footer: {
                    Text("Daily Habit mode gives you one unique prompt per day. Once you complete your daily writing, the next prompt will unlock tomorrow. This helps you build a consistent writing habit and avoid prompt overload.")
                }
                .listRowBackground(themeManager.effectiveTheme.elementBackground)
                
                // Appearance Section
                Section("Appearance") {
                    NavigationLink {
                        ThemeSelectionView()
                            .environmentObject(themeManager)
                    } label: {
                        HStack {
                            Text("Theme")
                            Spacer()
                            Text(themeManager.currentTheme.displayName)
                                .foregroundColor(themeManager.effectiveTheme.accent)
                        }
                    }
                }
                .listRowBackground(themeManager.effectiveTheme.elementBackground)
                
                // Notifications Section
                Section("Notifications") {
                    NavigationLink {
                        NotificationSettingsView()
                            .environmentObject(themeManager)
                    } label: {
                        HStack {
                            Text("Notification Settings")
                            Spacer()
                            if NotificationManager.shared.isNotificationsDisabled() {
                                Image(systemName: "bell.slash")
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                }
                .listRowBackground(themeManager.effectiveTheme.elementBackground)
                
                // iCloud Section
                Section("iCloud") {
                    Toggle("Use iCloud Sync", isOn: viewModel.useCloudSyncBinding)
                        .tint(themeManager.effectiveTheme.accent)
                    
                    NavigationLink("View iCloud Details") {
                        CloudDetailsView()
                            .environmentObject(themeManager)
                            .environmentObject(viewModel)
                    }
                    
                    Button("Backup to iCloud") {
                        isBackingUp = true
                        Task {
                            await viewModel.backupToCloud()
                            isBackingUp = false
                        }
                    }
                    .disabled(isBackingUp || isRestoring)
                    
                    Button("Restore from iCloud") {
                        isRestoring = true
                        Task {
                            await viewModel.restoreFromCloud()
                            isRestoring = false
                        }
                    }
                    .disabled(isBackingUp || isRestoring)
                }
                .listRowBackground(themeManager.effectiveTheme.elementBackground)
                
                // Information Section
                Section("Information") {
                    NavigationLink("About") {
                        AboutInspirationView()
                            .environmentObject(themeManager)
                    }
                    
                    NavigationLink("Privacy Policy") {
                        PrivacyPolicyView()
                            .environmentObject(themeManager)
                    }
                    
                    NavigationLink("Terms of Service") {
                        TermsOfServiceView()
                            .environmentObject(themeManager)
                    }
                    
                    NavigationLink("Credits") {
                        CreditsView()
                            .environmentObject(themeManager)
                    }
                }
                .listRowBackground(themeManager.effectiveTheme.elementBackground)
                
                // Development Section (Debug builds only)
                if Bundle.main.isDebugBuild {
                    Section("Development") {
                        NavigationLink("Development") {
                            DevelopmentView()
                                .environmentObject(themeManager)
                                .environmentObject(viewModel)
                        }
                    }
                    .listRowBackground(themeManager.effectiveTheme.elementBackground)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .tint(themeManager.effectiveTheme.accent)
        .onChange(of: reminderEnabled) { oldValue, newValue in
            // Immediately schedule or cancel notifications when toggle changes
            // TODO: Add push notification functionality
            Task {
                if newValue {
                    // Check if we have notification permissions
                    NotificationManager.shared.checkAuthorizationStatus { isAuthorized in
                        if !isAuthorized {
                            // Request permissions if not authorized
                            NotificationManager.shared.requestAuthorization()
                        }
                    }
                    
                    // Schedule notification for the current reminder time
                    NotificationManager.shared.scheduleDailyReminder(
                        at: reminderTimeDate,
                        enabled: true
                    )
                } else {
                    // Cancel notifications
                    NotificationManager.shared.scheduleDailyReminder(
                        at: reminderTimeDate,
                        enabled: false
                    )
                }
            }
        }
        .onChange(of: reminderTimeDate) { oldValue, newValue in
            // Update notification time if reminders are enabled
            if reminderEnabled {
                Task {
                    NotificationManager.shared.scheduleDailyReminder(
                        at: newValue,
                        enabled: true
                    )
                }
            }
        }
        .alert("Daily Habit Writing", isPresented: $showAppleIntelligenceAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Daily Habit mode gives you one unique prompt per day. Once you complete your daily writing, the next prompt will unlock tomorrow. This helps you build a consistent writing habit and avoid prompt overload.")
        }
    }
    
    // MARK: - Computed Properties
    
    private var dailyWritingUnlockText: String {
        let hasWritten = viewModel.hasWrittenToday
        
        if !hasWritten {
            return "Available Now"
        } else {
            return timeUntilNextDay
        }
    }
    
    private var dailyWritingUnlockColor: Color {
        if viewModel.hasWrittenToday {
            return themeManager.effectiveTheme.accent
        } else {
            return themeManager.effectiveTheme.subtitle
        }
    }
    
    private var timeUntilNextDay: String {
        let calendar = Calendar.current
        let now = Date()
        
        // Get tomorrow at midnight
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
              let tomorrowMidnight = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: tomorrow) else {
            return "Available"
        }
        
        let timeInterval = tomorrowMidnight.timeIntervalSince(now)
        let hours = Int(timeInterval) / 3600
        let minutes = Int(timeInterval) % 3600 / 60
        
        if hours > 0 {
            return "in \(hours) hour\(hours == 1 ? "" : "s")"
        } else if minutes > 0 {
            return "in \(minutes) minute\(minutes == 1 ? "" : "s")"
        } else {
            return "Available"
        }
    }
}

