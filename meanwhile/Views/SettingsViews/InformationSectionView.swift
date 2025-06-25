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
            VStack(spacing: 0) {
                NavigationLink {
                    CreditsView()
                } label: {
                    infoRow(title: "Credits", trailing: "v\(appVersion)")
                }
                .buttonStyle(PlainButtonStyle())
                Divider()
                NavigationLink {
                    PrivacyPolicyView()
                        .environmentObject(themeManager)
                } label: {
                    infoRow(title: "Privacy Policy")
                }
                .buttonStyle(PlainButtonStyle())
                Divider()
                NavigationLink {
                    TermsOfServiceView()
                        .environmentObject(themeManager)
                } label: {
                    infoRow(title: "Terms of Service")
                }
                .buttonStyle(PlainButtonStyle())
                Divider()
                NavigationLink {
                    AboutInspirationView()
                        .environmentObject(themeManager)
                } label: {
                    infoRow(title: "Inspiration")
                }
                .buttonStyle(PlainButtonStyle())
            }
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
            .padding(.horizontal, 0)
        } header: {
            HStack {
                Spacer()
                Text("Information")
                    .font(.headline)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 12)
                    .background(themeManager.effectiveTheme.elementBackground)
                    .clipShape(Capsule())
                    .foregroundColor(themeManager.effectiveTheme.title)
                Spacer()
            }
            .padding(.bottom, 8)
        }
        .foregroundColor(themeManager.effectiveTheme.text)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
    
    @ViewBuilder
    private func infoRow(title: String, trailing: String? = nil) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let trailing = trailing {
                Text(trailing)
                    .foregroundColor(.gray)
            }
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(themeManager.effectiveTheme.subtitle)
        }
        .padding()
        .contentShape(Rectangle())
    }
    
    private func rateApp() {
        let lastPromptDate = UserDefaults.standard.object(forKey: "lastReviewPromptDate") as? Date
        let now = Date()
        
        // Check if a day has passed since the last prompt
        if lastPromptDate == nil || now.timeIntervalSince(lastPromptDate!) > 24 * 60 * 60 {
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
                UserDefaults.standard.set(now, forKey: "lastReviewPromptDate")
            }
        }
    }
} 
