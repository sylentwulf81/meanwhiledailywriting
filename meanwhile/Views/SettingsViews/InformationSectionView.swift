import SwiftUI
import StoreKit

struct InformationSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @State private var showCredits = false
    @State private var showResetAlert = false
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    
    var body: some View {
        Section {
            VStack {
                NavigationLink(destination: CreditsView()) {
                    HStack {
                        Text("Credits")
                        Spacer()
                        Text("v\(appVersion)")
                            .foregroundColor(.gray)
                    }
                }
                
                Divider()
                
                Button(action: {
                    rateApp()
                }) {
                    HStack {
                        Text("Rate the App")
                        Spacer()
                    }
                }
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        } header: {
            Text("Information")
                .foregroundColor(themeManager.effectiveTheme.title)
                .font(.headline)
                .padding(.leading, 20)
                .padding(.bottom, 8)
        }
        .foregroundColor(themeManager.effectiveTheme.text)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
    
    private func rateApp() {
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
        }
    }
} 