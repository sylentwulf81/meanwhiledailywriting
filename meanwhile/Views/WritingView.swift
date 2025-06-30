import SwiftUI

struct WritingView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @Environment(\.dismiss) var dismiss
    
    // State for the new entry
    @State private var content: String
    @State private var currentPrompt: String
    
    // Genre picker state - use PromptGenre enum values
    private static let genres: [PromptGenre] = PromptGenre.allCases
    @State private var selectedGenre: PromptGenre = .personal
    
    // Settings state from AppStorage
    @AppStorage("writingMode") private var writingMode: WritingEntry.WritingMode = .dailyHabit
    @AppStorage("minimumWordCountValue") private var minWordCount = 100
    
    // Local state
    @State private var wordCount = 0
    @State private var showingExitConfirm = false
    
    // Callback to save the entry
    var onSave: (WritingEntry) -> Void
    
    init(prompt: String? = nil, content: String = "", genre: String? = nil, onSave: @escaping (WritingEntry) -> Void) {
        self.onSave = onSave
        self._content = State(initialValue: content)
        // If a prompt is provided (i.e., we are editing an existing entry), use it.
        if let providedPrompt = prompt {
            self._currentPrompt = State(initialValue: providedPrompt)
        } else {
            // This is a new entry. Fetch the prompt for the provided genre or default to Personal.
            let genreKey = genre ?? "Personal"
            let promptGenre = PromptGenre(rawValue: genreKey) ?? .personal
            let prompt = PromptManager.shared.getPrompt(for: promptGenre)
            self._currentPrompt = State(initialValue: prompt)
            self._selectedGenre = State(initialValue: promptGenre)
        }
    }

    // Helper to get a prompt for a genre using PromptManager
    private static func promptForGenre(_ genre: PromptGenre) -> String {
        return PromptManager.shared.getPrompt(for: genre)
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
        if writingMode == .storyteller || writingMode == .freewrite {
            return themeManager.effectiveTheme.accent // Always accent color in storyteller and freewrite modes
        }
        return wordCountGoalMet ? themeManager.effectiveTheme.accent : .red
    }
    
    // MARK: - Body
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
            }
            .padding(.top)
            
            if writingMode != .freewrite {
                promptSection
            }
            
            TextEditor(text: $content)
                .scrollContentBackground(.hidden)
                .foregroundColor(themeManager.effectiveTheme.text)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(themeManager.effectiveTheme.elementBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(themeManager.effectiveTheme.accent, lineWidth: 1)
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
            if content.isEmpty && writingMode != .freewrite {
                currentPrompt = Self.promptForGenre(selectedGenre)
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
                    .padding(12)
            }
            .frame(minHeight: 60) // Ensure it has a reasonable minimum height
            
            Text(selectedGenre.displayName)
                .font(.caption)
                .foregroundColor(themeManager.effectiveTheme.subtitle)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(themeManager.effectiveTheme.elementBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(themeManager.effectiveTheme.accent, lineWidth: 1)
        )
        .padding(.horizontal)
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
            
            Picker("Genre", selection: $selectedGenre) {
                ForEach(Self.genres, id: \.self) { genre in
                    Text(genre.displayName)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .fixedSize(horizontal: true, vertical: false)
                        .tag(genre)
                }
            }
            .pickerStyle(.menu)
            .frame(minWidth: 100, maxWidth: 140)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                Group {
                    if #available(iOS 26.0, *) {
                        Capsule()
                            .fill(themeManager.effectiveTheme.elementBackground)
                            .overlay(Capsule().stroke(themeManager.effectiveTheme.accent, lineWidth: 1))
                            //.glassEffect(.regular.interactive())
                    } else {
                        Capsule()
                            .fill(themeManager.effectiveTheme.elementBackground)
                            .overlay(Capsule().stroke(themeManager.effectiveTheme.accent, lineWidth: 1))
                    }
                }
            )
            .foregroundColor(themeManager.effectiveTheme.text)
            .font(.caption)
            .onChange(of: selectedGenre) { newGenre in
                currentPrompt = Self.promptForGenre(newGenre)
            }
        }
        .font(.caption)
        .foregroundColor(themeManager.effectiveTheme.subtitle)
        .padding()
        .background(.thinMaterial)
    }
    
    // MARK: - Methods
    private func saveEntry() {
        let promptText = writingMode == .freewrite ? "Freewriting" : currentPrompt
        let newEntry = WritingEntry(
            prompt: promptText,
            content: content,
            writingMode: writingMode,
            genre1: writingMode == .freewrite ? nil : selectedGenre.rawValue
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
    }
}

