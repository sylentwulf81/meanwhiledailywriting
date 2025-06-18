import SwiftUI

struct WritingSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var writingMode: WritingEntry.WritingMode
    @Binding var maxWordCount: Int
    @Binding var hasSeenModeExplanation: Bool
    @Binding var showModeExplanationSheet: Bool
    var showToast: (String) -> Void

    var body: some View {
        Section {
            VStack {
                Picker("Writing Mode", selection: $writingMode) {
                    ForEach([WritingEntry.WritingMode.dailyHabit, WritingEntry.WritingMode.storyteller], id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: writingMode) { oldMode, newMode in
                    showToast("Writing mode changed to \(newMode.displayName)")
                    if newMode == .storyteller && !hasSeenModeExplanation {
                        showModeExplanationSheet = true
                    }
                }
                
                if writingMode == .dailyHabit {
                    Divider()
                    Toggle("Disable Word Count Minimum", isOn: Binding(
                        get: { maxWordCount == 0 },
                        set: { isDisabled in
                            maxWordCount = isDisabled ? 0 : 100
                        }
                    ))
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
            Text("Writing")
                .foregroundColor(themeManager.effectiveTheme.title)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .foregroundColor(themeManager.effectiveTheme.text)
    }
}
