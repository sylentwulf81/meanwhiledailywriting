import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var languageManager: LanguageManager
    @ObservedObject var viewModel: WritingViewModel
    
    // AppStorage variables
    @AppStorage("writingMode") var writingMode = "dailyHabit"
    @AppStorage("minimumWordCountValue") var minimumWordCountValue: Int = 100
    @AppStorage("developerSettingsEnabled") var developerSettingsEnabled = false
    @AppStorage("useCloudStorage") private var useCloudStorage = true
    @AppStorage("isPreviewMode") private var isPreviewMode: Bool = false
    @AppStorage("isPreviewModeEnabled") private var isPreviewModeEnabled: Bool = false
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00" // Default to 7:00 PM
    
    // State variables
    @State private var showDeveloperModeAlert = false
    @State private var showResetDataAlert = false
    @State private var showWritingModeInfo = false
    @State private var isRestoring = false
    @State private var isBackingUp = false
    @State private var showRestoreAlert = false
    @State private var showBackupAlert = false
    @State private var showRestoreError = false
    @State private var showBackupSuccess = false
    @State private var showBackupError = false
    @State private var showPreviewModeAlert = false
    @State private var restoreErrorMessage = ""
    @State private var backupErrorMessage = ""
    @State private var backupSuccessMessage = ""
    @State private var reminderTimeDate: Date = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: "19:00") ?? Date()
    }()
    @State private var showHabitsResetAlert = false
    @State private var showCloudWarning = false
    
    var body: some View {
        Form {
            // Writing section
            WritingSectionView(viewModel: viewModel)
            
            // Appearance section
            Section {
                NavigationLink {
                    ThemeSelectionView()
                } label: {
                    HStack {
                        Text("Appearance".localized)
                            .foregroundColor(themeManager.currentTheme.text)
                        Spacer()
                        Text(themeManager.currentTheme.displayName)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
                
                // Add Language settings link
                /* Temporarily hidden until more text fields are localized
                NavigationLink {
                    LanguageSettingsView(languageManager: self.languageManager)
                } label: {
                    HStack {
                        Text("Language".localized)
                            .foregroundColor(themeManager.currentTheme.text)
                        Spacer()
                        Text(languageManager.currentLanguage.localizedName)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
                */
            } header: {
                Text("Display".localized)
                    .foregroundColor(themeManager.currentTheme.title)
            }
            
            // Information section
            InformationSectionView(viewModel: viewModel)
            
            // Progress & Stats section
            ProgressSectionView()
            
            // iCloud section
            ICloudSectionView(
                viewModel: viewModel,
                useCloudStorage: $useCloudStorage,
                showCloudWarning: $showCloudWarning,
                isBackingUp: $isBackingUp,
                isRestoring: $isRestoring,
                showBackupSuccess: $showBackupSuccess,
                showRestoreError: $showRestoreError,
                backupSuccessMessage: $backupSuccessMessage,
                restoreErrorMessage: $restoreErrorMessage,
                isPreviewModeActive: isPreviewModeActive
            )
            
            // Reminder section
            ReminderSectionView(
                reminderEnabled: $reminderEnabled,
                reminderTimeDate: $reminderTimeDate,
                reminderTimeString: $reminderTimeString
            )
            
            // Development section (moved to the bottom)
            if developerSettingsEnabled {
                DevelopmentSectionView(viewModel: viewModel)
            }
        }
        .navigationTitle("Settings".localized)
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(themeManager.currentTheme.background)
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 20)
        }
        .preferredColorScheme(themeManager.currentTheme.preferredColorScheme)
        .alert("Writing Modes".localized, isPresented: $showWritingModeInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Daily Habit: Minimum 100 words with no maximum. Entries are tagged as daily writings.\n\nStoryteller: Write up to 1000 words. These entries can be edited later and are tagged as stories.".localized)
        }
        .alert("Reset All Data".localized, isPresented: $showResetDataAlert) {
            Button("Cancel".localized, role: .cancel) {}
            Button("Reset Everything".localized, role: .destructive) {
                resetAllUserData()
            }
        } message: {
            Text("⚠️ WARNING: This will delete / reset ALL app data including entries and persistent settings. This action cannot be undone.".localized)
        }
        .onAppear {
            // Initialize reminderTimeDate from the stored string
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            if let date = formatter.date(from: reminderTimeString) {
                reminderTimeDate = date
            }
        }
        // Listen for language changes
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LanguageChanged"))) { _ in
            // Force view to refresh
            self.languageManager.objectWillChange.send()
        }
    }
    
    // MARK: - Helper Functions
    
    private var isPreviewModeActive: Bool {
        // First do a quick check of the flags
        let flagsActive = isPreviewMode || isPreviewModeEnabled
        
        // If flags show inactive, we're done
        if !flagsActive {
            return false
        }
        
        // If flags show active, check for seed data as confirmation
        return viewModel.entries.contains(where: {
            $0.content.contains("I found it when the floorboard creaked") ||
            $0.content.contains("mysterious object you found")
        })
    }
    
    private func resetAllUserData() {
        // Clear all entries
        viewModel.entries = []
        
        // Reset user preferences while preserving developer mode
        let developerMode = developerSettingsEnabled
        
        // Remove all user defaults
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        
        // Reset streak data
        HabitsManager.shared.resetAllData()
        
        // Restore developer mode if it was enabled
        if developerMode {
            developerSettingsEnabled = true
        }
        
        // Reset writing settings to defaults
        writingMode = "dailyHabit"
        minimumWordCountValue = 100
        
        // Notify the app
        NotificationCenter.default.post(name: Notification.Name("AppDataReset"), object: nil)
    }
}
