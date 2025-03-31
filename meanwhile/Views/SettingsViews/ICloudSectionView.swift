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
    
    @State private var showBackupError = false
    @State private var backupErrorMessage = ""
    @State private var isSyncingHabits = false
    @State private var showHabitSyncSuccess = false
    @State private var showHabitSyncError = false
    @State private var habitSyncErrorMessage = ""
    
    // Preview mode removed
    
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
                .disabled(isBackingUp || isRestoring)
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
                .disabled(isBackingUp || isRestoring)
                .alert("Restore Error", isPresented: $showRestoreError) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(restoreErrorMessage)
                }
            }
            
            // Add habit sync button
            Button(action: {
                Task {
                    await syncHabitsData()
                }
            }) {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("Force Sync Habit Data")
                    if isSyncingHabits {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            .disabled(isSyncingHabits || isBackingUp || isRestoring)
        }
        .alert("Sync Complete", isPresented: $showHabitSyncSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Habit data has been synchronized successfully.")
        }
        .alert("Sync Error", isPresented: $showHabitSyncError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(habitSyncErrorMessage)
        }
    }
    
    private func syncHabitsData() async {
        await MainActor.run {
            isSyncingHabits = true
        }
        
        do {
            try await HabitsManager.forceFullSync()
            await MainActor.run {
                showHabitSyncSuccess = true
            }
        } catch {
            await MainActor.run {
                habitSyncErrorMessage = error.localizedDescription
                showHabitSyncError = true
            }
        }
        
        await MainActor.run {
            isSyncingHabits = false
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
                
                // Sync habits data with restored entries
                Task {
                    try? await HabitsManager.shared.syncWithEntriesData()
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