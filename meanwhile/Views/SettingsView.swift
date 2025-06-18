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
    
    // Reminder state
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderTime") private var reminderTimeString = "19:00"
    @State private var reminderTimeDate: Date = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: UserDefaults.standard.string(forKey: "reminderTime") ?? "19:00") ?? Date()
    }()
    
    // Reset data alert state
    @State private var showResetDataAlert = false
    
    // iCloud Section States
    @State private var isBackingUp = false
    @State private var isRestoring = false
    @State private var showCloudWarning = false

    var writingSection: some View {
        WritingSectionView(
            writingMode: $writingMode,
            maxWordCount: $maxWordCount,
            hasSeenModeExplanation: $hasSeenModeExplanation,
            showModeExplanationSheet: $showModeExplanationSheet,
            showToast: showToast
        )
        .environmentObject(themeManager)
    }
    
    var generalSection: some View {
        GeneralSectionView()
            .environmentObject(themeManager)
    }
    
    var reminderSection: some View {
        ReminderSectionView(
            reminderEnabled: $reminderEnabled,
            reminderTimeDate: $reminderTimeDate,
            reminderTimeString: $reminderTimeString
        )
        .environmentObject(themeManager)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
    
    var appearanceSection: some View {
        AppearanceSectionView()
            .environmentObject(themeManager)
    }
    
    var iCloudSettingsSection: some View {
        ICloudSectionView(
            useCloudStorage: viewModel.useCloudSyncBinding,
            showCloudWarning: $showCloudWarning,
            isBackingUp: $isBackingUp,
            isRestoring: $isRestoring,
            backupAction: {
                Task { await viewModel.backupToCloud() }
            },
            restoreAction: {
                Task { await viewModel.restoreFromCloud() }
            }
        )
        .environmentObject(themeManager)
        .environmentObject(viewModel)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
    
    #if DEBUG
    var testingSection: some View {
        TestingSectionView()
            .environmentObject(themeManager)
    }
    #endif
    
    var informationSection: some View {
        InformationSectionView()
            .environmentObject(viewModel)
            .environmentObject(themeManager)
    }
    
    var body: some View {
        NavigationStack {
            List {
                writingSection
                generalSection
                reminderSection
                appearanceSection
                iCloudSettingsSection
                #if DEBUG
                testingSection
                #endif
                informationSection
            }
            .scrollContentBackground(.hidden)
            .listStyle(.plain)
            .background(themeManager.effectiveTheme.background)
            .navigationTitle("Settings")
        }
        .alert(toastMessage, isPresented: $showModeChangeToast) {
            Button("OK", role: .cancel) { }
        }
        .sheet(isPresented: $showModeExplanationSheet, onDismiss: {
            hasSeenModeExplanation = true
        }) {
            ModeExplanationView()
        }
        .alert("Reset All Data?", isPresented: $showResetDataAlert, actions: {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                Task {
                    await viewModel.clearEntries()
                }
            }
        }, message: {
            Text("This will permanently delete all entries, settings, and progress. This action cannot be undone.")
        })
        .onAppear {
            reminderTimeDate = getReminderTimeDate()
        }
        .onChange(of: reminderTimeDate) { _, newDate in
            setReminderTime(newDate)
        }
        .onChange(of: reminderEnabled) { _, isEnabled in
            setReminderTime(reminderTimeDate)
            if isEnabled {
                NotificationManager.shared.requestAuthorization()
            }
        }
    }

    // MARK: - Helper Methods

    private func showToast(message: String) {
        self.toastMessage = message
        self.showModeChangeToast = true
    }
    
    private func getReminderTimeDate() -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: reminderTimeString) ?? Date()
    }

    private func setReminderTime(_ date: Date) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        reminderTimeString = formatter.string(from: date)
        NotificationManager.shared.scheduleDailyReminder(at: date, enabled: reminderEnabled)
    }
}

// MARK: - Section Views

private struct GeneralSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Section {
            NavigationLink(destination: GeneralSettingsView()) {
                Text("General")
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        } header: {
            Text("Data")
                .foregroundColor(themeManager.effectiveTheme.title)
                .font(.headline)
                .padding(.leading, 20)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(themeManager.effectiveTheme.background)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .foregroundColor(themeManager.effectiveTheme.text)
    }
}

private struct AppearanceSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Section {
            NavigationLink {
                ThemeSelectionView()
                    .environmentObject(themeManager)
            } label: {
                HStack {
                    Text("Theme")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Spacer()
                    Text(themeManager.currentTheme.displayName)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .font(.caption)
                }
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        } header: {
            Text("Appearance")
                .foregroundColor(themeManager.effectiveTheme.title)
                .font(.headline)
                .padding(.leading, 20)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(themeManager.effectiveTheme.background)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}

#if DEBUG
private struct TestingSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showingClearCacheAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        Section {
            // First item in the section
            NavigationLink("Prompt Generation Test") {
                if #available(iOS 26.0, *) {
                    PromptGenerationTestView()
                } else {
                    Text("Requires iOS 26 or later.")
                }
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            
            // Second item - View Cached Prompts
            NavigationLink("View Cached Prompts") {
                CachedPromptsDebugView()
                    .environmentObject(themeManager)
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            
            // Safe Area Test View
            NavigationLink("Safe Area Test") {
                SafeAreaTestView()
                    .environmentObject(themeManager)
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            
            // Third item in the section
            Button("Clear All Cached Prompts") {
                PromptManager.shared.clearAllPrompts()
                alertMessage = "All cached prompts have been cleared."
                showingClearCacheAlert = true
            }
            .foregroundColor(.red)
            .padding()
            .frame(maxWidth: .infinity) // Make button take full width
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        } header: {
            Text("Testing")
                .foregroundColor(themeManager.effectiveTheme.title)
                .font(.headline)
                .padding(.leading, 20)
                .padding(.bottom, 8)
        }
        .foregroundColor(themeManager.effectiveTheme.text)
        .alert("Cache Cleared", isPresented: $showingClearCacheAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
}

private struct SafeAreaTestView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var testMode = 0
    
    var body: some View {
        Group {
            switch testMode {
            case 0:
                // Original approach
                ZStack {
                    Color.red
                        .ignoresSafeArea(.all)
                    
                    VStack {
                        Text("Test Mode 0: Original")
                            .font(.title)
                            .foregroundColor(.white)
                        
                        Text("Basic ignoresSafeArea(.all)")
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                
            case 1:
                // Try with explicit edges
                ZStack {
                    Color.blue
                        .ignoresSafeArea(.all, edges: .all)
                    
                    VStack {
                        Text("Test Mode 1: Explicit Edges")
                            .font(.title)
                            .foregroundColor(.white)
                        
                        Text("ignoresSafeArea(.all, edges: .all)")
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                
            case 2:
                // Try without navigation
                Color.green
                    .ignoresSafeArea(.all)
                    .overlay(
                        VStack {
                            Text("Test Mode 2: No Navigation")
                                .font(.title)
                                .foregroundColor(.white)
                            
                            Text("Removed ZStack, using overlay")
                                .foregroundColor(.white)
                                .padding()
                        }
                    )
                
            case 3:
                // Try with frame
                Color.purple
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea(.all)
                    .overlay(
                        VStack {
                            Text("Test Mode 3: With Frame")
                                .font(.title)
                                .foregroundColor(.white)
                            
                            Text("Added explicit frame before ignoresSafeArea")
                                .foregroundColor(.white)
                                .padding()
                        }
                    )
            case 4:
                // Try with deprecated edgesIgnoringSafeArea
                ZStack {
                    Color.orange
                        .edgesIgnoringSafeArea(.all)
                    
                    VStack {
                        Text("Test Mode 4: Legacy API")
                            .font(.title)
                            .foregroundColor(.white)
                        
                        Text("Using deprecated .edgesIgnoringSafeArea(.all)")
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                
            default:
                // Fallback
                Color.gray
                    .ignoresSafeArea(.all)
                    .overlay(
                        Text("Unknown test mode")
                            .foregroundColor(.white)
                    )
            }
        }
        .navigationTitle("Safe Area Test")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Next (\(testMode))") {
                    testMode = (testMode + 1) % 5
                }
                .foregroundColor(.white)
            }
        }
    }
}
#endif

// MARK: - Debug Views

#if DEBUG
private struct CachedPromptsDebugView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var promptManager = PromptManager.shared
    
    var body: some View {
        List {
            ForEach(PromptGenre.allCases) { genre in
                Section(genre.rawValue) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cached Prompt:")
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                        
                        Text(promptManager.getPrompt(for: genre))
                            .font(.body)
                            .foregroundColor(themeManager.effectiveTheme.text)
                            .padding(12)
                            .background(themeManager.effectiveTheme.elementBackground)
                            .cornerRadius(8)
                        
                        Text("Fallback Prompt:")
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .padding(.top, 4)
                        
                        Text(genre.fallbackPrompt)
                            .font(.body)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .italic()
                            .padding(12)
                            .background(themeManager.effectiveTheme.background)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(themeManager.effectiveTheme.subtitle.opacity(0.3), lineWidth: 1)
                            )
                        
                        Text("Meta Prompt (AI Instruction):")
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .padding(.top, 4)
                        
                        Text(genre.metaPrompt)
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .padding(8)
                            .background(themeManager.effectiveTheme.background)
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(themeManager.effectiveTheme.subtitle.opacity(0.2), lineWidth: 1)
                            )
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(themeManager.effectiveTheme.background)
        .navigationTitle("Cached Prompts")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Refresh") {
                    Task {
                        await promptManager.generateDailyPromptsIfNeeded()
                    }
                }
                .foregroundColor(themeManager.effectiveTheme.accent)
            }
        }
    }
}
#endif

