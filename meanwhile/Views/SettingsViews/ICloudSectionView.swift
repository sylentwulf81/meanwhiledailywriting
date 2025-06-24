import SwiftUI

struct ICloudSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    @Binding var useCloudStorage: Bool
    @Binding var showCloudWarning: Bool
    @Binding var isBackingUp: Bool
    @Binding var isRestoring: Bool
    var backupAction: () -> Void
    var restoreAction: () -> Void
    
    @State private var showBackupError = false
    @State private var backupErrorMessage = ""
    @State private var backupSuccessMessage = ""
    @State private var showBackupSuccess = false
    @State private var restoreErrorMessage = ""
    @State private var showRestoreError = false
    @State private var showingResetConfirmation = false
    
    var body: some View {
        VStack(spacing: 12) {
            Toggle("Enable iCloud Sync", isOn: $useCloudStorage)
                .tint(themeManager.effectiveTheme.accent)
                .onChange(of: useCloudStorage) { oldValue, newValue in
                    if newValue {
                        showCloudWarning = true
                    }
                }
            
            if useCloudStorage {
                Divider()
                
                Button(action: backupAction) {
                    HStack {
                        Text("Backup Now")
                        Spacer()
                        if isBackingUp {
                            ProgressView()
                        }
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isBackingUp || isRestoring)
                .font(.body)
                .foregroundColor(themeManager.effectiveTheme.text)
                
                Divider()
                
                Button(action: restoreAction) {
                    HStack {
                        Text("Restore from Backup")
                        Spacer()
                        if isRestoring {
                            ProgressView()
                        }
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isBackingUp || isRestoring)
                .font(.body)
                .foregroundColor(themeManager.effectiveTheme.text)
                
                Divider()
                
                Button(action: {
                    Task {
                        try? await viewModel.manualSyncWithCloud()
                    }
                }) {
                    HStack {
                        Text("Sync with iCloud")
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .font(.body)
                .foregroundColor(themeManager.effectiveTheme.text)
                
                Divider()
                
                Button(role: .destructive) {
                    print("Reset Guide Progress button tapped")
                    showingResetConfirmation = true
                } label: {
                    HStack {
                        Text("Reset Guide Progress")
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .font(.body)
                .foregroundColor(themeManager.effectiveTheme.text)
            }
        }
        .padding()
        .background(themeManager.effectiveTheme.elementBackground)
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        .alert("Are you sure?", isPresented: $showingResetConfirmation) {
            Button("Reset", role: .destructive) {
                GuideCompletionManager.shared.clearCompletedGuides()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "This will reset all your progress in the Writing Guides. This action cannot be undone."
            )
        }
        .foregroundColor(themeManager.effectiveTheme.text)
    }
} 
