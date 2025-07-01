import SwiftUI

struct SettingsICloudSectionView: View {
    @Binding var isBackingUp: Bool
    @Binding var isRestoring: Bool
    var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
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
                    Image(systemName: "chevron.right")
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .font(.caption)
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
    }
} 
