import SwiftUI

struct GenreSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    
    var body: some View {
        Form {
            Section {
                ForEach(PromptGenre.allCases, id: \.self) { genre in
                    Button(action: {
                        viewModel.changeGenre(genre)
                    }) {
                        HStack {
                            Text(genre.rawValue)
                                .foregroundColor(themeManager.currentTheme.text)
                            Spacer()
                            if viewModel.selectedGenre == genre {
                                Image(systemName: "checkmark")
                                    .foregroundColor(themeManager.currentTheme.accent)
                            }
                        }
                    }
                }
            } header: {
                Text("Select Writing Style")
                    .foregroundColor(themeManager.currentTheme.title)
            } footer: {
                Text(viewModel.selectedGenre.promptContext)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
        }
        .navigationTitle("Writing Style")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(themeManager.currentTheme.background)
    }
}

#Preview {
    NavigationView {
        GenreSettingsView(viewModel: WritingViewModel())
            .environmentObject(ThemeManager())
    }
} 