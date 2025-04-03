import SwiftUI

struct DevelopmentSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    var body: some View {
        Section(header: Text("Development")
            .foregroundColor(themeManager.currentTheme.title)) {
            NavigationLink(destination: DevelopmentSettingsView()
                .environmentObject(viewModel)
                .environmentObject(themeManager)) {
                Label("Development Settings", systemImage: "hammer")
                    .foregroundColor(themeManager.currentTheme.text)
            }
        }
    }
} 