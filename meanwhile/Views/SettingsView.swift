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
    @State private var currentTime = Date()
    @State private var timer: Timer?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Writing Section
                    Text("Writing")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    VStack(spacing: 0) {
                        // Daily Writing Unlock Indicator
                        HStack {
                            Text("Daily Writing Unlock:")
                                .foregroundColor(themeManager.effectiveTheme.text)
                            Spacer()
                            Text(dailyWritingUnlockText)
                                .foregroundColor(dailyWritingUnlockColor)
                                .fontWeight(.medium)
                        }
                        .padding()
                        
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

                    // Appearance Section
                    Text("Appearance")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    VStack(spacing: 0) {
                        NavigationLink(destination: ThemeSelectionView().environmentObject(themeManager)) {
                            HStack {
                                Text("Theme")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                                Text(themeManager.currentTheme.displayName)
                                    .foregroundColor(themeManager.effectiveTheme.accent)
                            }
                            .padding()
                        }
                    }
                    .background(themeManager.effectiveTheme.elementBackground)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                    .padding(.horizontal)

                    // iCloud Section
                    Text("iCloud")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    VStack(spacing: 0) {
                        Toggle("Use iCloud Sync", isOn: viewModel.useCloudSyncBinding)
                            .tint(themeManager.effectiveTheme.accent)
                            .padding()
                        Divider()
                        NavigationLink(destination: CloudDetailsView().environmentObject(themeManager).environmentObject(viewModel)) {
                            HStack {
                                Text("View iCloud Details")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                            }
                            .padding()
                        }
                        Divider()
                        Button(action: {
                            isBackingUp = true
                            Task {
                                await viewModel.backupToCloud()
                                isBackingUp = false
                            }
                        }) {
                            HStack {
                                if isBackingUp {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .padding(.trailing, 8)
                                }
                                Text("Backup to iCloud")
                                    .foregroundColor(themeManager.effectiveTheme.accent)
                                Spacer()
                            }
                            .padding()
                        }
                        .disabled(isBackingUp || isRestoring)
                        Divider()
                        Button(action: {
                            isRestoring = true
                            Task {
                                await viewModel.restoreFromCloud()
                                isRestoring = false
                            }
                        }) {
                            HStack {
                                if isRestoring {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .padding(.trailing, 8)
                                }
                                Text("Restore from iCloud")
                                    .foregroundColor(themeManager.effectiveTheme.accent)
                                Spacer()
                            }
                            .padding()
                        }
                        .disabled(isBackingUp || isRestoring)
                    }
                    .background(themeManager.effectiveTheme.elementBackground)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                    .padding(.horizontal)

                    // Information Section
                    Text("Information")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    VStack(spacing: 0) {
                        NavigationLink(destination: CreditsView().environmentObject(themeManager)) {
                            HStack {
                                Text("Credits")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                            }
                            .padding()
                        }
                        Divider()
                        NavigationLink(destination: PrivacyPolicyView().environmentObject(themeManager)) {
                            HStack {
                                Text("Privacy Policy")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                            }
                            .padding()
                        }
                        Divider()
                        NavigationLink(destination: TermsOfServiceView().environmentObject(themeManager)) {
                            HStack {
                                Text("Terms of Service")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                            }
                            .padding()
                        }
                        Divider()
                        NavigationLink(destination: AboutInspirationView().environmentObject(themeManager)) {
                            HStack {
                                Text("About Inspiration")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                            }
                            .padding()
                        }
                    }
                    .background(themeManager.effectiveTheme.elementBackground)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                    .padding(.horizontal)

                    // Testing Section (Debug builds only)
                    if Bundle.main.isDebugBuild {
                        Text("Testing")
                            .font(.headline)
                            .foregroundColor(themeManager.effectiveTheme.title)
                            .padding(.horizontal)
                        VStack(spacing: 0) {
                            if #available(iOS 26.0, *) {
                                NavigationLink(destination: PromptGenerationTestView().environmentObject(themeManager)) {
                                    HStack {
                                        Text("LLM Prompt Testing")
                                            .foregroundColor(themeManager.effectiveTheme.text)
                                        Spacer()
                                    }
                                    .padding()
                                }
                                Divider()
                                
                                NavigationLink(destination: PromptCacheView().environmentObject(themeManager)) {
                                    HStack {
                                        Text("View Daily Prompts")
                                            .foregroundColor(themeManager.effectiveTheme.text)
                                        Spacer()
                                    }
                                    .padding()
                                }
                                Divider()
                            } else {
                                HStack {
                                    Text("LLM Prompt Testing")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("iOS 26+ required")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                Divider()
                                
                                HStack {
                                    Text("View Daily Prompts")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("iOS 26+ required")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                Divider()
                            }
                            Button(action: {
                                Task {
                                    await viewModel.regenerateAllPromptsForToday()
                                }
                            }) {
                                HStack {
                                    Text("Regenerate All Prompts for Today")
                                        .foregroundColor(themeManager.effectiveTheme.accent)
                                    Spacer()
                                }
                                .padding()
                            }
                        }
                        .background(themeManager.effectiveTheme.elementBackground)
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical, 24)
            }
            .background(themeManager.effectiveTheme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .onAppear {
                startTimer()
                Task {
                    await viewModel.refreshDailyHabitStatus()
                }
            }
            .onDisappear {
                stopTimer()
            }
        }
    }
    
    // MARK: - Timer Management
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            currentTime = Date()
            Task {
                await viewModel.refreshDailyHabitStatus()
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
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
        let now = currentTime
        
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

