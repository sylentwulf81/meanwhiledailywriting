import SwiftUI

struct GeneralSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showingResetConfirmation = false

    var body: some View {
        Form {
            Section(header: Text("Guide Progress")) {
                Button(role: .destructive) {
                    showingResetConfirmation = true
                } label: {
                    Text("Reset Completed Guides")
                }
            }
        }
        .navigationTitle("General")
        .navigationBarTitleDisplayMode(.inline)
        .background(themeManager.currentTheme.background)
        .scrollContentBackground(.hidden)
        .alert("Are you sure?", isPresented: $showingResetConfirmation) {
            Button("Reset", role: .destructive) {
                GuideCompletionManager.shared.clearCompletedGuides()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "This will reset all your progress in the Writing Guides. This action cannot be undone."
            )
        }
    }
}

#Preview {
    NavigationView {
        GeneralSettingsView()
            .environmentObject(ThemeManager.shared)
    }
}
