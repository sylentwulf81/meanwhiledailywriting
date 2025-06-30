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
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00"
    @AppStorage("showDebugSection") private var showDebugSection = false
    @State private var reminderTimeDate: Date = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: UserDefaults.standard.string(forKey: "reminderTime") ?? "19:00") ?? Date()
    }()
    @State private var showCloudWarning = false
    @State private var isBackingUp = false
    @State private var isRestoring = false
    @State private var showBackupSuccess = false
    @State private var showRestoreError = false
    @State private var backupSuccessMessage = ""
    @State private var restoreErrorMessage = ""
    @State private var showAppleIntelligenceAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Writing Section
                    Text("Writing")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    SettingsWritingSectionView(
                        reminderEnabled: $reminderEnabled,
                        reminderTimeDate: $reminderTimeDate,
                        dailyWritingUnlockText: dailyWritingUnlockText,
                        dailyWritingUnlockColor: dailyWritingUnlockColor,
                        themeManager: themeManager
                    )
                    .environmentObject(themeManager)

                    // Appearance Section
                    Text("Appearance")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    SettingsAppearanceSectionView()
                        .environmentObject(themeManager)

                    // iCloud Section
                    Text("iCloud")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    SettingsICloudSectionView(
                        isBackingUp: $isBackingUp,
                        isRestoring: $isRestoring,
                        viewModel: viewModel,
                        themeManager: themeManager
                    )
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)

                    // Information Section
                    Text("Information")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    SettingsInformationSectionView()
                        .environmentObject(themeManager)

                    // Testing Section (Debug builds only)
                    if Bundle.main.isDebugBuild {
                        SettingsTestingSectionView(
                            showAppleIntelligenceAlert: $showAppleIntelligenceAlert
                        )
                        .environmentObject(themeManager)
                        .environmentObject(viewModel)
                    }
                }
                .padding(.vertical, 24)
            }
            .background(themeManager.effectiveTheme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .onAppear {
                // No longer need timer or refresh calls
            }
            .onDisappear {
                // No longer need to stop timer
            }
            .onChange(of: reminderEnabled) { oldValue, newValue in
                // Immediately schedule or cancel notifications when toggle changes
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
                        await NotificationManager.shared.scheduleDailyReminder(
                            at: reminderTimeDate,
                            enabled: true
                        )
                    } else {
                        // Cancel notifications
                        await NotificationManager.shared.scheduleDailyReminder(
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
                        await NotificationManager.shared.scheduleDailyReminder(
                            at: newValue,
                            enabled: true
                        )
                    }
                }
            }
            .alert("Requires Apple Intelligence", isPresented: $showAppleIntelligenceAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("LLM Prompt Testing requires Apple Intelligence, which is available on devices running iOS 26 or later with on-device Foundation Models support.")
            }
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

