import SwiftUI

struct InformationSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    var viewModel: WritingViewModel
    
    var body: some View {
        Section(header: Text("Information")
            .foregroundColor(themeManager.currentTheme.title)) {
            NavigationLink("About Meanwhile", destination: AboutView(viewModel: viewModel))
                .foregroundColor(themeManager.currentTheme.text)
            NavigationLink("Inspiration", destination: AboutInspirationView())
                .foregroundColor(themeManager.currentTheme.text)
        }
    }
} 