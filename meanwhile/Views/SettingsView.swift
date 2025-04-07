import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @AppStorage("writingMode") private var writingMode = WritingEntry.WritingMode.dailyHabit
    @AppStorage("maxWordCount") private var maxWordCount: Int = 100
    @State private var showModeChangeToast = false
    @State private var toastMessage = ""
    @State private var showModeExplanationSheet = false
    @AppStorage("hasSeenModeExplanation") private var hasSeenModeExplanation = false
    
    // Add ReminderSectionView state
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00"
    @State private var reminderTimeDate: Date = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: UserDefaults.standard.string(forKey: "reminderTime") ?? "19:00") ?? Date()
    }()
    
    // Add ICloudSectionView state
    @State private var showCloudWarning = false
    @State private var isBackingUp = false
    @State private var isRestoring = false
    @State private var showBackupSuccess = false
    @State private var showRestoreError = false
    @State private var backupSuccessMessage = ""
    @State private var restoreErrorMessage = ""
    
    // Add reset data alert state
    @State private var showResetDataAlert = false
    
    var body: some View {
        List {
            // Writing Mode section
            Section {
                Picker("Writing Mode", selection: $writingMode) {
                    ForEach([WritingEntry.WritingMode.dailyHabit, WritingEntry.WritingMode.storyteller], id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .onChange(of: writingMode) { oldMode, newMode in
                    showToast(message: "Writing mode changed to \(newMode.displayName)")
                    
                    if newMode == .storyteller && !hasSeenModeExplanation {
                        showModeExplanationSheet = true
                    }
                }
                
                if writingMode == .dailyHabit {
                    Toggle("Disable Word Count Minimum", isOn: Binding(
                        get: { maxWordCount == 0 },
                        set: { isDisabled in
                            maxWordCount = isDisabled ? 0 : 100
                        }
                    ))
                    .tint(themeManager.effectiveTheme.accent)
                    
                    if maxWordCount > 0 {
                        Stepper(value: $maxWordCount, in: 50...10000, step: 50) {
                            Text("\(maxWordCount) word minimum")
                                .foregroundColor(themeManager.effectiveTheme.text)
                        }
                    }
                }
            } header: {
                Text("Writing")
                    .foregroundColor(themeManager.effectiveTheme.title)
            }
            
            // Reminder section (restored)
            ReminderSectionView(
                reminderEnabled: $reminderEnabled,
                reminderTimeDate: $reminderTimeDate,
                reminderTimeString: $reminderTimeString
            )
            
            // Appearance section
            Section {
                NavigationLink {
                    ThemeSelectionView()
                        .environmentObject(themeManager)
                } label: {
                    HStack {
                        Text("Appearance")
                            .foregroundColor(themeManager.effectiveTheme.text)
                        Spacer()
                        Text(themeManager.currentTheme.displayName)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                    }
                }
            } header: {
                Text("Display")
                    .foregroundColor(themeManager.effectiveTheme.title)
            }
            
            // iCloud Section (restored)
            ICloudSectionView(
                useCloudStorage: viewModel.useCloudSyncBinding,
                showCloudWarning: $showCloudWarning,
                isBackingUp: $isBackingUp, 
                isRestoring: $isRestoring,
                showBackupSuccess: $showBackupSuccess,
                showRestoreError: $showRestoreError,
                backupSuccessMessage: $backupSuccessMessage,
                restoreErrorMessage: $restoreErrorMessage
            )
            
            // Information section
            InformationSectionView()
                .environmentObject(viewModel)
            
            // Developer section 
            #if DEBUG
            DeveloperSectionView(showResetDataAlert: $showResetDataAlert)
            #endif
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(themeManager.effectiveTheme.background)
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 40)
        }
        .overlay(alignment: .top) {
            if showModeChangeToast {
                Text(toastMessage)
                    .font(.caption)
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(themeManager.effectiveTheme.elementBackground.opacity(0.9))
                    .clipShape(Capsule())
                    .shadow(radius: 2)
                    .padding(.top, 10)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.3), value: showModeChangeToast)
            }
        }
        .sheet(isPresented: $showModeExplanationSheet, onDismiss: { hasSeenModeExplanation = true }) {
            // Explanation Sheet Content
            VStack(spacing: 20) {
                Text("Daily Habit vs. Storyteller")
                    .font(.title2).fontWeight(.bold)
                
                VStack(alignment: .leading, spacing: 15) {
                    Text("**Daily Habit** mode is for your core practice: capturing thoughts, feelings, and experiences regularly.")

                    Text("This mode is designed to help you build a consistent habit of writing, which is key to building a strong writing practice.")
                    
                    Text("**Storyteller** mode is for freeform creative writing, like short stories or scenes, without the daily pressure or word count minimum.")

                    Text("This mode is designed to help you explore your creativity and imagination, without the daily pressure or word count minimum.")
                    
                    Text("Feel free to explore Storyteller mode! Just remember the value of your daily habit for consistent self-reflection and growth.")
                        .italic()
                }
                
                Spacer() // Push button to bottom
                
                Button("Got it!") {
                    showModeExplanationSheet = false // Dismiss the sheet
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .presentationDetents([.medium]) // Make the sheet medium height
        }
        .alert("Reset App Data", isPresented: $showResetDataAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                Task {
                    try? await viewModel.clearEntries()
                }
            }
        } message: {
            Text("This will permanently delete all your writing entries. This action cannot be undone.")
        }
        .onAppear {
            // Initialize reminder time
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            if let date = formatter.date(from: reminderTimeString) {
                reminderTimeDate = date
            }
        }
    }
    
    private func showToast(message: String) {
        toastMessage = message
        showModeChangeToast = true
        
        // Hide the toast after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showModeChangeToast = false
        }
    }
}
