import SwiftUI

struct DevelopmentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @State private var showAppleIntelligenceAlert = false
    @State private var showOnboardingResetAlert = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Prompts Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Prompts")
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
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                                        .font(.caption)
                                }
                                .padding()
                            }
                            Divider()
                        } else {
                            HStack {
                                Text("LLM Prompt Testing")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Button(action: {
                                    showAppleIntelligenceAlert = true
                                }) {
                                    Image(systemName: "info.circle")
                                        .foregroundColor(themeManager.effectiveTheme.accent)
                                        .font(.caption)
                                }
                            }
                            .padding()
                            Divider()
                        }
                        
                        NavigationLink(destination: PromptCacheView().environmentObject(themeManager)) {
                            HStack {
                                Text("View Daily Prompts")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                                    .font(.caption)
                            }
                            .padding()
                        }
                        Divider()
                        
                        Button(action: {
                            Task {
                                await viewModel.regenerateAllPromptsForToday()
                            }
                        }) {
                            HStack {
                                Text("Regenerate Today's Prompts")
                                    .foregroundColor(themeManager.effectiveTheme.accent)
                                Spacer()
                            }
                            .padding()
                        }
                        Divider()
                        
                        Button(action: {
                            Task {
                                await PromptManager.shared.manualSyncPromptCache()
                            }
                        }) {
                            HStack {
                                Text("Sync Prompt Cache to iCloud")
                                    .foregroundColor(themeManager.effectiveTheme.accent)
                                Spacer()
                            }
                            .padding()
                        }
                        Divider()
                        
                        Button(action: {
                            Task {
                                await PromptManager.shared.manualRestorePromptCache()
                            }
                        }) {
                            HStack {
                                Text("Restore Prompt Cache from iCloud")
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
                
                // Interactions Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Interactions")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    
                    VStack(spacing: 0) {
                        Button(action: {
                            showOnboardingResetAlert = true
                        }) {
                            HStack {
                                Text("Reset Onboarding Flow")
                                    .foregroundColor(.red)
                                Spacer()
                            }
                            .padding()
                        }
                        
                        Text("Resets the onboarding flow so it will be shown again on next app launch.")
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .padding(.horizontal)
                            .padding(.bottom, 8)
                        
                        Divider()
                        
                        NavigationLink(destination: MilestonePopupTestView().environmentObject(themeManager)) {
                            HStack {
                                Text("Milestone Popup Testing")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                                    .font(.caption)
                            }
                            .padding()
                        }
                        Divider()
                        
                        NavigationLink(destination: LaunchImageTestView().environmentObject(themeManager)) {
                            HStack {
                                Text("Launch Image Testing")
                                    .foregroundColor(themeManager.effectiveTheme.text)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                                    .font(.caption)
                            }
                            .padding()
                        }
                    }
                    .background(themeManager.effectiveTheme.elementBackground)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                    .padding(.horizontal)
                }
                
                // Demo Content Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Demo Content")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.horizontal)
                    
                    VStack(spacing: 0) {
                        Toggle("Enable Demo Mode", isOn: Binding(
                            get: { viewModel.enableSeedContent },
                            set: { newValue in
                                viewModel.enableSeedContent = newValue
                            }
                        ))
                        .tint(themeManager.effectiveTheme.accent)
                        .padding()
                        
                        Text("When enabled, your current entries are saved and replaced with demo content. Toggle off to restore your original entries.")
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .padding(.horizontal)
                            .padding(.bottom, 8)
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
        .navigationTitle("Development")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Reset Onboarding", isPresented: $showOnboardingResetAlert, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                UserDefaults.standard.set(false, forKey: "hasSeenOnboarding")
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Onboarding will be shown again the next time you launch the app.")
        }
        .alert("Requires Apple Intelligence", isPresented: $showAppleIntelligenceAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("LLM Prompt Testing requires Apple Intelligence, which is available on devices running iOS 26 or later with on-device Foundation Models support.")
        }
    }
} 