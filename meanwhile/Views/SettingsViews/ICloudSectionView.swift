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
        Section {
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
                    .disabled(isBackingUp || isRestoring)
                    .font(.body)
                    .foregroundColor(themeManager.effectiveTheme.text)
                    
                    Divider()
                    
                    Button(role: .destructive) {
                        showingResetConfirmation = true
                    } label: {
                        HStack {
                            Text("Reset Guide Progress")
                            Spacer()
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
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
        } header: {
            HStack {
                Spacer()
                Text("Data & iCloud")
                    .font(.headline)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 12)
                    .background(themeManager.effectiveTheme.elementBackground)
                    .clipShape(Capsule())
                    .foregroundColor(themeManager.effectiveTheme.title)
                Spacer()
            }
            .padding(.bottom, 8)
        }
        .foregroundColor(themeManager.effectiveTheme.text)
    }
    
    nonisolated private func backupEntries() {
        Task {
            await backupToCloud()
        }
    }
    
    nonisolated private func restoreEntries() {
        Task {
            await restoreFromCloud()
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
