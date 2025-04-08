import SwiftUI

struct InformationSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    // Removed viewModel dependency as it's not used here directly anymore
    // @EnvironmentObject var viewModel: WritingViewModel
    
    var body: some View {
        Section(header: Text("Information")
            .foregroundColor(themeManager.effectiveTheme.title)) {
            // Removed About/Version Link
            // NavigationLink("About Meanwhile", destination: AboutView()
            //     .environmentObject(viewModel))
            //     .foregroundColor(themeManager.effectiveTheme.text)

            NavigationLink("Credits", destination: CreditsView())
                .foregroundColor(themeManager.effectiveTheme.text)

            NavigationLink("Privacy Policy", destination: PrivacyPolicyView())
                .foregroundColor(themeManager.effectiveTheme.text)
            
            NavigationLink("Terms of Service", destination: TermsOfServiceView())
                .foregroundColor(themeManager.effectiveTheme.text)

            NavigationLink("Inspiration", destination: AboutInspirationView())
                .foregroundColor(themeManager.effectiveTheme.text)
        }
    }
} 