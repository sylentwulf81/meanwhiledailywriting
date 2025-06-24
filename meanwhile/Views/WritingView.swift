import SwiftUI
import FoundationModels

@available(iOS 26.0, *)
struct WritingView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @Environment(\.dismiss) var dismiss
    
    // State for the new entry
    @State private var content: String
    @State private var currentPrompt: String
    
    // Settings state from AppStorage
    @AppStorage("writingMode") private var writingMode: WritingEntry.WritingMode = .dailyHabit
    @AppStorage("minimumWordCountValue") private var minWordCount = 100
    @AppStorage("selectedPromptGenre") private var selectedGenre: PromptGenre = .personal

    // Local state
    @State private var wordCount = 0
    @State private var showingExitConfirm = false
    @State private var isGeneratingNewPrompt = false
    
    // Callback to save the entry
    var onSave: (WritingEntry) -> Void
    
    init(prompt: String? = nil, content: String = "", onSave: @escaping (WritingEntry) -> Void) {
        self.onSave = onSave
        self._content = State(initialValue: content)
        
        // If a prompt is provided (i.e., we are editing an existing entry), use it.
        if let providedPrompt = prompt {
            self._currentPrompt = State(initialValue: providedPrompt)
        } else {
            // This is a new entry. We need to fetch the daily prompt for the *currently selected genre*.
            // We can now directly access the @AppStorage-wrapped 'selectedGenre' property after self has been initialized.
            // However, we can't do that before calling `self.init`, so we need a temporary solution.
            // The best approach is to fetch it onAppear. For the initializer, we'll start with a placeholder.
            self._currentPrompt = State(initialValue: "Loading prompt...")
        }
    }

    // MARK: - Computed Properties
    private var wordCountGoalMet: Bool {
        wordCount >= minWordCount
    }

    private var isSaveDisabled: Bool {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedContent.isEmpty {
            return true // Always disable if empty
        }
        
        // In Daily Habit mode, check word count. Otherwise, save is always enabled.
        return writingMode == .dailyHabit && !wordCountGoalMet
    }

    private var wordCountColor: Color {
        if writingMode == .storyteller {
            return themeManager.effectiveTheme.accent // Always accent color in storyteller mode
        }
        return wordCountGoalMet ? themeManager.effectiveTheme.accent : .red
    }
    
    // MARK: - Body
    var body: some View {
        VStack(spacing: 0) {
            promptSection
                .padding(.horizontal)
            
            TextEditor(text: $content)
                .scrollContentBackground(.hidden)
                .foregroundColor(themeManager.effectiveTheme.text)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(themeManager.effectiveTheme.elementBackground.opacity(0.5))
                )
                .padding(.horizontal)
                .padding(.top, 8)
            
            statusBar
        }
        .background(themeManager.effectiveTheme.background)
        .navigationTitle(writingMode.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .interactiveDismissDisabled(!content.isEmpty)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 12) {
                    // Close button
                    Button(action: {
                        handleClose()
                    }) {
                        Image(systemName: "x.circle")
                            .font(.title2)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                            .frame(width: 32, height: 32)
                    }
                    
                    // Save button
                    Button(action: {
                        saveEntry()
                    }) {
                        Image(systemName: "checkmark.circle")
                            .font(.title2)
                            .foregroundColor(isSaveDisabled ? 
                                themeManager.effectiveTheme.subtitle.opacity(0.5) : 
                                themeManager.effectiveTheme.accent)
                            .frame(width: 32, height: 32)
                    }
                    .disabled(isSaveDisabled)
                }
            }
        }
        .onChange(of: content) { _, newValue in
            wordCount = newValue.split { $0.isWhitespace || $0.isNewline }.count
        }
        .alert("Discard Changes?", isPresented: $showingExitConfirm) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep Writing", role: .cancel) {}
        } message: {
            Text("If you close this screen, your writing will not be saved.")
        }
        .onAppear {
            if content.isEmpty {
                currentPrompt = PromptManager.shared.getPrompt(for: selectedGenre)
            }
        }
    }
    
    // MARK: - Subviews
    private var promptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Wrap the prompt in a scroll view to handle long prompts
            ScrollView {
                Text(currentPrompt)
                    .font(.body)
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 60) // Ensure it has a reasonable minimum height
            
            HStack {
                Text(selectedGenre.rawValue)
                    .font(.caption)
                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                Spacer()
                Button(action: generateNewPrompt) {
                    if isGeneratingNewPrompt {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.clockwise")
                        Text("New Prompt")
                    }
                }
                .font(.caption)
                .disabled(isGeneratingNewPrompt)
            }
        }
        .padding()
        .background(themeManager.effectiveTheme.elementBackground.opacity(0.5))
        .cornerRadius(12)
    }

    private var statusBar: some View {
        HStack {
            Text("Words: ")
            Text("\(wordCount)")
                .foregroundColor(wordCountColor)
                .fontWeight(.bold)
            
            if writingMode == .dailyHabit {
                Text("/ \(minWordCount)")
            }
            Spacer()
        }
        .font(.caption)
        .foregroundColor(themeManager.effectiveTheme.subtitle)
        .padding()
        .background(.thinMaterial)
    }
    
    // MARK: - Methods
    private func saveEntry() {
        let newEntry = WritingEntry(
            prompt: currentPrompt,
            content: content,
            writingMode: writingMode,
            genre: selectedGenre.rawValue
        )
        onSave(newEntry)
        dismiss()
    }
    
    private func handleClose() {
        if content.isEmpty {
            dismiss()
        } else {
            showingExitConfirm = true
        }
    }
    
    private func generateNewPrompt() {
        isGeneratingNewPrompt = true
        Task {
            // Check if Foundation Models are available before proceeding
            if #available(iOS 26.0, *) {
                let systemModel = SystemLanguageModel.default
                guard systemModel.isAvailable else {
                    // Fall back to a generic prompt if Foundation Models aren't available
                    await MainActor.run {
                        self.currentPrompt = selectedGenre.fallbackPrompt
                        self.isGeneratingNewPrompt = false
                    }
                    return
                }
                
                do {
                    let session = LanguageModelSession()
                    let stream = session.streamResponse(to: selectedGenre.metaPrompt)
                    
                    // Clear the prompt on the main thread before starting
                    await MainActor.run {
                        self.currentPrompt = ""
                    }
                    
                    // The stream provides the full cumulative text at each step.
                    // We assign it directly to get the live typing effect.
                    for try await cumulativeText in stream {
                        await MainActor.run {
                            self.currentPrompt = cumulativeText
                        }
                    }
                } catch {
                    // Handle specific voucher error and other errors
                    await MainActor.run {
                        if error.localizedDescription.contains("voucher_get_current_persona_originator_info") {
                            print("⚠️ Foundation Models system error - using fallback prompt")
                        }
                        self.currentPrompt = selectedGenre.fallbackPrompt
                    }
                }
            } else {
                // iOS version doesn't support Foundation Models
                await MainActor.run {
                    self.currentPrompt = selectedGenre.fallbackPrompt
                }
            }
            
            // Final state update
            await MainActor.run {
                isGeneratingNewPrompt = false
            }
        }
    }
}

// MARK: - Component Views

struct PromptCardView: View {
    let prompt: String
    let isAIGenerated: Bool
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's Prompt")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text(prompt)
                .font(.body)
                .foregroundColor(themeManager.currentTheme.text)
                .fixedSize(horizontal: false, vertical: true)
            
            if isAIGenerated {
                HStack {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.accent)
                    Text("AI Generated")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
            }
        }
        .padding()
        .background(themeManager.currentTheme.elementBackground)
        .cornerRadius(12)
        .shadow(color: themeManager.currentTheme.accent.opacity(0.08), radius: 6, y: 2)
    }
}

struct WordCountView: View {
    let wordCount: Int
    let textColor: Color
    let subtitleColor: Color
    
    var body: some View {
        HStack {
            Text("Word count:")
                .foregroundColor(subtitleColor)
            Text("\(wordCount)")
                .foregroundColor(textColor)
            Spacer()
        }
        .font(.caption)
    }
}

// MARK: - Preview

#Preview {
    // Wrap in NavigationView for preview context
    NavigationView {
        if #available(iOS 26.0, *) {
            WritingView(onSave: { _ in /* Preview action */ })
                .environmentObject(ThemeManager.shared)
                .environmentObject(WritingViewModel())
            // Add navigation bar items for preview if needed
                .navigationTitle("New Entry")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Save") { /* Preview action */ }
                    }
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") { /* Preview action */ }
                    }
                }
        } else {
            // Fallback on earlier versions
        }
    }
}
