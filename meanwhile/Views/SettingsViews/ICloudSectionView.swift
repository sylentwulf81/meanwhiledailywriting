import SwiftUI

struct ICloudSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    
    @Binding var useCloudStorage: Bool
    @Binding var showCloudWarning: Bool
    @Binding var isBackingUp: Bool
    @Binding var isRestoring: Bool
    @Binding var showBackupSuccess: Bool
    @Binding var showRestoreError: Bool
    @Binding var backupSuccessMessage: String
    @Binding var restoreErrorMessage: String
    
    let isPreviewModeActive: Bool
    
    var body: some View {
        Section(header: Text("iCloud")) {
            Toggle(isOn: $useCloudStorage) {
                HStack {
                    Image(systemName: "icloud")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 20, height: 20)
                    Text("Use iCloud Sync")
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: themeManager.currentTheme.accent))
            .alert(isPresented: $showCloudWarning) {
                Alert(
                    title: Text("Disable iCloud?"),
                    message: Text("Disabling iCloud synchronization will keep your entries only on this device. Any entries that exist only in the cloud will not be available until you re-enable sync."),
                    primaryButton: .destructive(Text("Disable Sync")) {
                        useCloudStorage = false
                    },
                    secondaryButton: .cancel {
                        useCloudStorage = true
                    }
                )
            }
            .disabled(isPreviewModeActive)
            
            if useCloudStorage {
                NavigationLink(destination: CloudDetailsView(entries: viewModel.entries)) {
                    HStack {
                        Image(systemName: "info.circle")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 20, height: 20)
                        Text("View iCloud Details")
                    }
                }
                
                CloudButtonView(
                    icon: "arrow.up.circle",
                    title: "Backup to iCloud",
                    isLoading: isBackingUp,
                    action: {
                        Task {
                            await backupToCloud()
                        }
                    }
                )
                .disabled(isBackingUp || isRestoring || isPreviewModeActive)
                .alert("Backup Complete", isPresented: $showBackupSuccess) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(backupSuccessMessage)
                }
                
                CloudButtonView(
                    icon: "arrow.down.circle",
                    title: "Restore from iCloud",
                    isLoading: isRestoring,
                    action: {
                        Task {
                            await restoreFromCloud()
                        }
                    }
                )
                .disabled(isBackingUp || isRestoring || isPreviewModeActive)
                .alert("Restore Error", isPresented: $showRestoreError) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(restoreErrorMessage)
                }
            }
        }
    }
    
    nonisolated private func backupToCloud() async {
        await MainActor.run {
            isBackingUp = true
        }
        
        // Get current entries
        let entries = await MainActor.run { viewModel.entries }
        
        // Upload each entry to ensure they're all synced
        var backupCount = 0
        for entry in entries {
            do {
                // Make sure to use updateEntry instead of saveEntry to preserve all properties
                try await CloudKitManager.shared.updateEntry(entry)
                print("Backed up entry: \(entry.id) - Favorite status: \(entry.isFavorite)")
                backupCount += 1
            } catch {
                print("Error backing up entry \(entry.id): \(error.localizedDescription)")
            }
        }
        
        let finalCount = backupCount
        await MainActor.run {
            backupSuccessMessage = "Successfully backed up \(finalCount) entries to iCloud."
            showBackupSuccess = true
            isBackingUp = false
        }
    }
    
    nonisolated private func restoreFromCloud() async {
        await MainActor.run {
            isRestoring = true
        }
        
        do {
            let entries = try await CloudKitManager.shared.forceRestoreFromCloud()
            
            // Process entries to ensure all properties are preserved
            for entry in entries {
                print("Restored entry: \(entry.id) - Favorite status: \(entry.isFavorite)")
            }
            
            await MainActor.run {
                viewModel.entries = entries
                
                // Also update the local store to ensure persistence
                for entry in entries {
                    viewModel.accessEntryStore.updateEntry(entry)
                }
                
                isRestoring = false
            }
        } catch {
            await MainActor.run {
                restoreErrorMessage = error.localizedDescription
                showRestoreError = true
                isRestoring = false
            }
        }
    }
} 