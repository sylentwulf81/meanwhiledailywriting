import SwiftUI

struct WritingSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @AppStorage("writingMode") var writingMode = WritingEntry.WritingMode.dailyHabit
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
                    Text("Daily Habit").tag(WritingEntry.WritingMode.dailyHabit)
                    Text("Storyteller").tag(WritingEntry.WritingMode.storyteller)
                    Text("Freewrite").tag(WritingEntry.WritingMode.freewrite)
                }
                .pickerStyle(.segmented)
                .tint(themeManager.currentTheme.accent)
                
                if writingMode == .dailyHabit {
                    Picker("Minimum Word Count", selection: $minimumWordCountValue) {
                        Text("100").tag(100)
                        Text("250").tag(250)
                        Text("300").tag(300)
                    }
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .tint(themeManager.currentTheme.accent)
                } else if writingMode == .storyteller {
                    Text("Maximum Word Count: 1000")
                        .foregroundColor(themeManager.currentTheme.subtitle)
                } else {
                    Text("No word count restrictions")
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
            } header: {
                Text("Writing Mode")
                    .foregroundColor(themeManager.currentTheme.title)
            }
            
            Section {
                if writingMode != .freewrite {
                    Picker("Writing Style", selection: $viewModel.selectedGenre) {
                        ForEach(PromptGenre.allCases, id: \.self) { genre in
                            Text(genre.rawValue).tag(genre)
                        }
                    }
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .tint(themeManager.currentTheme.accent)
                }
            } header: {
                if writingMode != .freewrite {
                    Text("Genre")
                        .foregroundColor(themeManager.currentTheme.title)
                }
            }
        }
        .navigationTitle("Writing Settings")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(themeManager.currentTheme.background)
        .alert("Writing Modes", isPresented: $showWritingModeInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Daily Habit: Minimum 100 words with no maximum. Entries are tagged as daily writings.\n\nStoryteller: Write up to 1000 words. These entries can be edited later and are tagged as stories.\n\nFreewrite: Write without prompts or word count restrictions. These entries can be edited later and are tagged as freewriting.")
        }
    }
}

#Preview {
    NavigationView {
        WritingSettingsView(viewModel: WritingViewModel())
            .environmentObject(ThemeManager())
    }
} 