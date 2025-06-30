import SwiftUI

struct SettingsInformationSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    var body: some View {
        VStack(spacing: 0) {
            NavigationLink(destination: CreditsView().environmentObject(themeManager)) {
                HStack {
                    Text("Credits")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .font(.caption)
                }
                .padding()
            }
            Divider()
            NavigationLink(destination: PrivacyPolicyView().environmentObject(themeManager)) {
                HStack {
                    Text("Privacy Policy")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .font(.caption)
                }
                .padding()
            }
            Divider()
            NavigationLink(destination: TermsOfServiceView().environmentObject(themeManager)) {
                HStack {
                    Text("Terms of Service")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .font(.caption)
                }
                .padding()
            }
            Divider()
            NavigationLink(destination: AboutInspirationView().environmentObject(themeManager)) {
                HStack {
                    Text("Inspiration")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .font(.caption)
                }
                .padding()
            }
        }
        .background(themeManager.effectiveTheme.elementBackground)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        .padding(.horizontal)
    }
} 