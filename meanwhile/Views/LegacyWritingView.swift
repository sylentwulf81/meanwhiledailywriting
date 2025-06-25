import SwiftUI

/// A simplified writing view for iOS 18 and below.
struct LegacyWritingView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var content: String = ""
    @State private var wordCount: Int = 0
    @State private var prompt: String = ""
    @State private var showingExitConfirm = false
    
    // Call when entry should be saved
    var onSave: (WritingEntry) -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Text(prompt.isEmpty ? "Loading prompt..." : prompt)
                .font(.body)
                .foregroundColor(themeManager.effectiveTheme.text)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(themeManager.effectiveTheme.elementBackground.opacity(0.5))
                .cornerRadius(12)
                .padding([.top, .horizontal])
            
            TextEditor(text: $content)
                .foregroundColor(themeManager.effectiveTheme.text)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(themeManager.effectiveTheme.elementBackground.opacity(0.5))
                )
                .padding(.horizontal)
                .padding(.top, 8)
                .onChange(of: content) { newValue in
                    wordCount = newValue.split { $0.isWhitespace || $0.isNewline }.count
                }
            
            HStack {
                Text("Words: ")
                Text("\(wordCount)")
                    .foregroundColor(wordCount >= 100 ? themeManager.effectiveTheme.accent : .red)
                    .fontWeight(.bold)
                Text("/ 100")
                Spacer()
            }
            .font(.caption)
            .foregroundColor(themeManager.effectiveTheme.subtitle)
            .padding()
            .background(Color(.systemGray6))
            
            HStack {
                Button("Cancel") {
                    if content.isEmpty {
                        dismiss()
                    } else {
                        showingExitConfirm = true
                    }
                }
                .foregroundColor(.red)
                Spacer()
                Button("Save") {
                    let newEntry = WritingEntry(prompt: prompt, content: content, writingMode: .dailyHabit, genre: "personal")
                    onSave(newEntry)
                    dismiss()
                }
                .disabled(content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || wordCount < 100)
            }
            .padding()
        }
        .background(themeManager.effectiveTheme.background)
        .navigationTitle("New Entry")
        .interactiveDismissDisabled(!content.isEmpty)
        .alert("Discard Changes?", isPresented: $showingExitConfirm) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep Writing", role: .cancel) { }
        } message: {
            Text("If you close this screen, your writing will not be saved.")
        }
        .onAppear {
            // Use the view model's current prompt or a default
            prompt = viewModel.currentPrompt.isEmpty ? "Write about anything on your mind today." : viewModel.currentPrompt
        }
    }
}

#if DEBUG
#Preview {
    LegacyWritingView { _ in }
        .environmentObject(ThemeManager.shared)
        .environmentObject(WritingViewModel())
}
#endif
