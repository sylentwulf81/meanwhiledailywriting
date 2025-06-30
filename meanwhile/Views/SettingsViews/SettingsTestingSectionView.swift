import SwiftUI

struct SettingsTestingSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @Binding var showAppleIntelligenceAlert: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Testing")
                .font(.headline)
                .foregroundColor(themeManager.effectiveTheme.title)
                .padding(.horizontal)
            VStack(spacing: 0) {
                NavigationLink(destination: DevelopmentView().environmentObject(themeManager).environmentObject(viewModel)) {
                    HStack {
                        Text("Development")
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
} 