import SwiftUI

struct DevelopmentSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let viewModel: WritingViewModel
    
    var body: some View {
        Section(header: Text("Development")
            .foregroundColor(themeManager.currentTheme.title)) {
            NavigationLink(destination: DevelopmentSettingsView(viewModel: viewModel)) {
                Label("Development Settings", systemImage: "hammer")
                    .foregroundColor(themeManager.currentTheme.text)
            }
        }
    }
} 