import SwiftUI

struct SubscriptionSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showSubscriptionView = false
    
    var body: some View {
        Section {
            Button {
                showSubscriptionView = true
            } label: {
                Label("Premium Features", systemImage: "star.fill")
                    .foregroundColor(themeManager.currentTheme.text)
            }
        } header: {
            Text("Premium")
                .foregroundColor(themeManager.currentTheme.title)
        }
        .sheet(isPresented: $showSubscriptionView) {
            SubscriptionView()
        }
    }
} 