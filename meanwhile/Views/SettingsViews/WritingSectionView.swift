import SwiftUI

struct WritingSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    var viewModel: WritingViewModel
    
    var body: some View {
        Section {
            NavigationLink {
                WritingSettingsView(viewModel: viewModel)
            } label: {
                Label("Writing Settings", systemImage: "pencil")
            }
        } header: {
            Text("Writing")
        }
    }
} 