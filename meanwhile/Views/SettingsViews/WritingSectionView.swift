// import FoundationModels // TODO: Uncomment when FoundationModels becomes available
import SwiftUI

struct WritingSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var writingMode: WritingEntry.WritingMode
    @Binding var maxWordCount: Int
    @Binding var hasSeenModeExplanation: Bool
    @Binding var showModeExplanationSheet: Bool
    var showToast: (String) -> Void

    @AppStorage("selectedPromptGenre") private var selectedGenre: PromptGenre = .personal

    var body: some View {
        Section {
            VStack {
                Picker("Writing Mode", selection: $writingMode) {
                    ForEach(
                        [
                            WritingEntry.WritingMode.dailyHabit,
                            WritingEntry.WritingMode.storyteller,
                            WritingEntry.WritingMode.freewrite,
                        ], id: \.self
                    ) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: writingMode) { newMode in
                    if (newMode == .storyteller || newMode == .freewrite) && !hasSeenModeExplanation {
                        showModeExplanationSheet = true
                    } else {
                        showToast("Writing mode changed to \(newMode.displayName)")
                    }
                }

                // The prompt genre selector is available for all writing modes except freewrite
                if writingMode != .freewrite {
                    Divider()
                    Picker("Prompt Genre", selection: $selectedGenre) {
                        ForEach(PromptGenre.allCases, id: \.self) { genre in
                            Text(genre.rawValue).tag(genre)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.vertical, 8)
                }

                if writingMode == .dailyHabit {
                    Divider()
                    Toggle(
                        "Disable Word Count Minimum",
                        isOn: Binding(
                            get: { maxWordCount == 0 },
                            set: { isDisabled in
                                maxWordCount = isDisabled ? 0 : 100
                            }
                        )
                    )
                    .tint(themeManager.effectiveTheme.accent)

                    if maxWordCount > 0 {
                        Divider()
                        Stepper(value: $maxWordCount, in: 50...10000, step: 50) {
                            Text("\(maxWordCount) word minimum")
                        }
                    }
                }
            }
            .padding()
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
        } header: {
            HStack {
                Spacer()
                Text("Writing")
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
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .foregroundColor(themeManager.effectiveTheme.text)
    }
}
