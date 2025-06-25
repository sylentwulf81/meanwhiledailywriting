import SwiftUI

struct LegacyWritingView: View {
    @State private var writingMode: WritingEntry.WritingMode
    @State private var prompt: String
    @State private var text: String = ""
    let onSave: (WritingEntry) -> Void

    init(
        writingMode: WritingEntry.WritingMode,
        prompt: String,
        onSave: @escaping (WritingEntry) -> Void
    ) {
        self._writingMode = State(initialValue: writingMode)
        self._prompt = State(initialValue: prompt)
        self.onSave = onSave
    }

    var body: some View {
        VStack {
            Text(prompt)
                .font(.headline)
                .padding()
            TextEditor(text: $text)
                .padding()
            Button("Save") {
                let entry = WritingEntry(
                    prompt: prompt,
                    content: text,
                    writingMode: writingMode,
                    genre: writingMode == .freewrite ? nil : "personal"
                )
                onSave(entry)
            }
            .padding()
        }
        .navigationTitle(writingMode.displayName)
    }
}

#Preview {
    NavigationStack {
        LegacyWritingView(
            writingMode: .dailyHabit,
            prompt: "Preview prompt",
            onSave: { _ in }
        )
    }
}
