import SwiftUI

struct DeveloperSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var showResetDataAlert: Bool
    
    var body: some View {
        Section(header: Text("Developer")
            .foregroundColor(themeManager.currentTheme.title)) {
            Button(role: .destructive, action: {
                showResetDataAlert = true
            }) {
                Label("Reset App Data", systemImage: "trash")
                    .foregroundColor(.red)
            }
        }
    }
} 