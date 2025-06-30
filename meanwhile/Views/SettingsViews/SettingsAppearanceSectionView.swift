import SwiftUI

struct SettingsAppearanceSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    var body: some View {
        VStack(spacing: 0) {
            NavigationLink(destination: ThemeSelectionView().environmentObject(themeManager)) {
                HStack {
                    Text("Theme")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Spacer()
                    Text(themeManager.currentTheme.displayName)
                        .foregroundColor(themeManager.effectiveTheme.accent)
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