import SwiftUI

struct WritingSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @AppStorage("writingMode") var writingMode = "dailyHabit"
    @AppStorage("minimumWordCountValue") var minimumWordCountValue: Int = 100
    @State private var showWritingModeInfo = false
    @ObservedObject var viewModel: WritingViewModel
    
    var body: some View {
        Form {
            Section {
                HStack {
                    Text("Writing Mode")
                        .foregroundColor(themeManager.currentTheme.text)
                    Spacer()
                    Button(action: {
                        showWritingModeInfo = true
                    }) {
                        Image(systemName: "info.circle")
                            .foregroundColor(themeManager.currentTheme.accent)
                    }
                }
                
                Picker("", selection: $writingMode) {
                    Text("Daily Habit").tag("dailyHabit")
                    Text("Storyteller").tag("storyteller")
                }
                .pickerStyle(.segmented)
                .tint(themeManager.currentTheme.accent)
                
                if writingMode == "dailyHabit" {
                    Picker("Minimum Word Count", selection: $minimumWordCountValue) {
                        Text("100").tag(100)
                        Text("250").tag(250)
                        Text("300").tag(300)
                    }
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .tint(themeManager.currentTheme.accent)
                } else {
                    Text("Maximum Word Count: 1000")
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
            } header: {
                Text("Writing Mode")
                    .foregroundColor(themeManager.currentTheme.title)
            }
            
            Section {
                NavigationLink(destination: GenreSettingsView(viewModel: viewModel)) {
                    HStack {
                        Text("Writing Style")
                            .foregroundColor(themeManager.currentTheme.text)
                        Spacer()
                        Text(viewModel.selectedGenre.rawValue)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
            } header: {
                Text("Genre")
                    .foregroundColor(themeManager.currentTheme.title)
            }
        }
        .navigationTitle("Writing Settings")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(themeManager.currentTheme.background)
        .alert("Writing Modes", isPresented: $showWritingModeInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Daily Habit: Minimum 100 words with no maximum. Entries are tagged as daily writings.\n\nStoryteller: Write up to 1000 words. These entries can be edited later and are tagged as stories.")
        }
    }
}

#Preview {
    NavigationView {
        WritingSettingsView(viewModel: WritingViewModel())
            .environmentObject(ThemeManager())
    }
} 