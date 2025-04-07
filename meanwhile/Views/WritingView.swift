import SwiftUI

// MARK: - Main Writing View
struct WritingView: View {
    @EnvironmentObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var networkMonitor: NetworkMonitor

    @State private var content: String = ""
    @State private var prompt: String = ""
    @State private var showingConfirmation: Bool = false
    @State private var showingCancelConfirmation: Bool = false
    @State private var wordCount: Int = 0
    @State private var sessionStartTime: Date = Date()
    @State private var isLoadingPrompt: Bool = false

    // Cached theme-related colors
    @State private var textEditorBackground: Color = .clear
    @State private var promptBackground: Color = .clear
    @State private var tagBackgroundColor: Color = .clear
    @State private var tagTextColor: Color = .clear

    // Storage keys
    private let draftContentKey = "draftWritingContent"
    private let draftPromptKey = "draftWritingPrompt"

    // App storage
    @AppStorage("writingMode") private var writingMode: WritingEntry.WritingMode = .dailyHabit
    @AppStorage("minimumWordCountValue") private var minimumWordCountValue = 100

    // For editing
    var editingEntry: WritingEntry?

    // Add this property at the top of WritingView struct
    @State private var draftSaveTask: Task<Void, Never>?

    init(editingEntry: WritingEntry? = nil) {
        self.editingEntry = editingEntry
    }

    var body: some View {
        NavigationView {
            ZStack {
                // Background
                themeManager.currentTheme.background
                    .ignoresSafeArea()

                // Main content
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        PromptSectionView(
                            prompt: prompt,
                            backgroundColor: promptBackground,
                            textColor: themeManager.currentTheme.text,
                            subtitleColor: themeManager.currentTheme.subtitle,
                            isLoading: isLoadingPrompt,
                            isAIGenerated: viewModel.isCurrentPromptAIGenerated
                        )
                        
                        // Genre selector
                        GenreSelectorView(
                            onGenreSelected: { newGenre in
                                // Show loading indicator
                                isLoadingPrompt = true
                                
                                // Then wait for the prompt to load asynchronously
                                Task {
                                    // Use the new method that waits for prompt loading
                                    do {
                                        let newPrompt = try await viewModel.changeGenreAndWait(newGenre)
                                    
                                    // Update the UI
                                    await MainActor.run {
                                        prompt = newPrompt
                                        // Save this prompt to UserDefaults to persist it
                                        UserDefaults.standard.set(prompt, forKey: draftPromptKey)
                                        isLoadingPrompt = false
                                    }
                                    } catch {
                                        await MainActor.run {
                                            print("Error changing genre: \(error.localizedDescription)")
                                            isLoadingPrompt = false
                                        }
                                    }
                                }
                            },
                            hasStartedWriting: editingEntry != nil || !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                            isEditing: editingEntry != nil
                        )
                        
                        WritingTextEditorView(
                            content: $content,
                            backgroundColor: textEditorBackground,
                            textColor: themeManager.currentTheme.text,
                            subtitleColor: themeManager.currentTheme.subtitle,
                            isStorytellerMode: writingMode == .storyteller
                        )
                        
                        DateAndModeTagView(
                            isEditing: editingEntry != nil,
                            writingMode: writingMode,
                            tagBackgroundColor: tagBackgroundColor,
                            tagTextColor: tagTextColor,
                            subtitleColor: themeManager.currentTheme.subtitle
                        )
                        
                        WordCountView(
                            wordCount: wordCount,
                            writingMode: writingMode,
                            minimumWordCount: minimumWordCountValue,
                            isBelowMinimum: isBelowMinimumWordCount,
                            isAboveMaximum: isAboveMaximumWordCount,
                            textColor: themeManager.currentTheme.text,
                            subtitleColor: themeManager.currentTheme.subtitle
                        )
                    }
                    .padding()
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    saveButton
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    cancelButton
                }
            }
        }
        .alert(editingEntry != nil ? "Confirm Update" : "Confirm Save", isPresented: $showingConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button(editingEntry != nil ? "Update" : "Save", role: .none) {
                if let entry = editingEntry {
                    // Update Existing Entry
                    Task {
                        do {
                            _ = try await viewModel.updateEntry(entry: entry, newContent: content)
                            // Moved inside Task, after await
                            await MainActor.run { clearDraftAndDismiss() } 
                        } catch {
                            print("Error updating entry: \(error.localizedDescription)")
                            // Handle error appropriately - maybe show an alert?
                        }
                    }
                } else {
                    // Save New Entry
                    Task {
                        do {
                            _ = try await viewModel.saveEntry(prompt: prompt, content: content)
                            // Moved inside Task, after await
                            await MainActor.run { clearDraftAndDismiss() } 
                        } catch {
                            print("Error saving entry: \(error.localizedDescription)")
                            // Handle error appropriately - maybe show an alert?
                        }
                    }
                }
            } message: {
                saveConfirmationMessage
            }
        }
        .alert("Discard Writing?", isPresented: $showingCancelConfirmation) {
            Button("Keep Writing", role: .cancel) { }
            Button("Discard", role: .destructive) {
                clearDraftAndDismiss()
            }
        } message: {
            Text("Are you sure you want to discard your writing? Your progress will be lost.")
        }
        .preferredColorScheme(themeManager.currentTheme.preferredColorScheme)
        .onAppear {
            updateThemeColors()
            loadInitialData()
            sessionStartTime = Date()
        }
        .onChange(of: content) { oldContent, newContent in
            // Cancel any pending save task
            draftSaveTask?.cancel()
            
            // Update word count immediately since it's UI critical
            let components = newContent.components(separatedBy: .whitespacesAndNewlines)
            wordCount = components.filter { !$0.isEmpty }.count
            
            // Debounce the draft save
            draftSaveTask = Task {
                try? await Task.sleep(nanoseconds: 500_000_000) // 500ms delay
                if !Task.isCancelled {
                    await MainActor.run {
                        saveDraftContent()
                    }
                }
            }
        }
        .onChange(of: writingMode) { _, newContent in
            updateThemeColors()
        }
        .interactiveDismissDisabled(content.trimmingCharacters(in: .whitespacesAndNewlines).count > 1)
        .onDisappear {
            draftSaveTask?.cancel()
            draftSaveTask = nil
        }
    }
    
    // MARK: - Extracted Views
    
    private var saveButton: some View {
        Button(editingEntry != nil ? "Update" : "Save") {
            showingConfirmation = true
        }
        .disabled(isSaveDisabled)
        .foregroundColor(themeManager.currentTheme.accent)
    }
    
    private var cancelButton: some View {
        Button("Cancel") {
            if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                clearDraftAndDismiss()
            } else {
                showingCancelConfirmation = true
            }
        }
        .foregroundColor(themeManager.currentTheme.accent)
    }
    
    private var saveConfirmationMessage: Text {
        if editingEntry != nil {
            return Text("Are you sure you want to update this entry?")
        } else {
            return Text("Are you sure you want to save this entry? Once saved, it cannot be edited further in Daily Habit mode.")
        }
    }

    // MARK: - Helper Properties & Methods

    private var isBelowMinimumWordCount: Bool {
        writingMode == .dailyHabit && wordCount < minimumWordCountValue
    }

    private var isAboveMaximumWordCount: Bool {
        return false
    }

    private var navigationTitle: String {
        editingEntry != nil ? "Edit Entry" : "New Entry"
    }

    private func updateThemeColors() {
        textEditorBackground = themeManager.currentTheme.callout.opacity(0.3)
        promptBackground = themeManager.currentTheme.callout.opacity(0.5)
        tagBackgroundColor = writingMode == .dailyHabit ? themeManager.currentTheme.accent.opacity(0.2) : Color.orange.opacity(0.2)
        tagTextColor = writingMode == .dailyHabit ? themeManager.currentTheme.accent : .orange
    }

    private func loadInitialData() {
        if let entry = editingEntry {
            content = entry.content
            prompt = entry.prompt
            writingMode = entry.writingMode
        } else {
            // Load draft content synchronously
            if let savedContent = UserDefaults.standard.string(forKey: draftContentKey),
               !savedContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                content = savedContent
            }
            
            // Load prompt asynchronously to avoid blocking UI
            Task {
                isLoadingPrompt = true
                if let savedPrompt = UserDefaults.standard.string(forKey: draftPromptKey) {
                    prompt = savedPrompt
                } else {
                    // Set the prompt based on the selected genre - use getCurrentPrompt for consistency
                    prompt = viewModel.getCurrentPrompt()
                }
                isLoadingPrompt = false
            }
        }
    }

    private var isSaveDisabled: Bool {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedContent.isEmpty {
            return true
        }
        
        // Only check minimum for daily habit, ignore maximum for storyteller
        if writingMode == .dailyHabit && isBelowMinimumWordCount {
            return true
        }
        
        return false
    }

    private func saveDraftContent() {
        if editingEntry == nil {
            UserDefaults.standard.set(content, forKey: draftContentKey)
            UserDefaults.standard.set(prompt, forKey: draftPromptKey)
        }
    }

    private func clearDraftAndDismiss() {
        UserDefaults.standard.removeObject(forKey: draftContentKey)
        UserDefaults.standard.removeObject(forKey: draftPromptKey)
        dismiss()
    }
}

// MARK: - Component Views

struct PromptSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    let prompt: String
    let backgroundColor: Color
    let textColor: Color
    let subtitleColor: Color
    let isLoading: Bool
    let isAIGenerated: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Prompt")
                    .font(.headline)
                    .foregroundColor(subtitleColor)
                
                if isAIGenerated {
                    Image(systemName: "sparkles")
                        .foregroundColor(themeManager.currentTheme.accent)
                        .font(.caption)
                }
            }

            if isLoading {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(backgroundColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
                        )
                    
                    VStack {
                        SwiftUI.ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                            .scaleEffect(1.0)
                        
                        Text("Loading prompt...")
                            .font(.caption)
                            .foregroundColor(subtitleColor)
                            .padding(.top, 4)
                    }
                }
                .frame(height: 100)
                .padding(.horizontal)
            } else {
                Text(prompt)
                    .foregroundColor(textColor)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(backgroundColor)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
                    )
            }
        }
    }
}

struct WritingTextEditorView: View {
    @Binding var content: String
    let backgroundColor: Color
    let textColor: Color
    let subtitleColor: Color
    let isStorytellerMode: Bool
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isStorytellerMode ? "Your Story" : "Your Writing")
                .font(.headline)
                .foregroundColor(subtitleColor)

            OptimizedTextEditor(text: $content)
                .foregroundColor(textColor)
                .frame(minHeight: 200)
                .padding(8)
                .background(backgroundColor)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
                )
        }
    }
}

struct DateAndModeTagView: View {
    let isEditing: Bool
    let writingMode: WritingEntry.WritingMode
    let tagBackgroundColor: Color
    let tagTextColor: Color
    let subtitleColor: Color
    
    var body: some View {
        HStack {
            Text(isEditing ? "Editing Entry" : Date().formatted(date: .long, time: .omitted))
                .font(.subheadline)
                .foregroundColor(subtitleColor)

            Spacer()

            // Writing mode tag
            Text(writingMode.displayName)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(tagBackgroundColor)
                .foregroundColor(tagTextColor)
                .cornerRadius(4)
        }
    }
}

struct WordCountView: View {
    let wordCount: Int
    let writingMode: WritingEntry.WritingMode
    let minimumWordCount: Int
    let isBelowMinimum: Bool
    let isAboveMaximum: Bool
    let textColor: Color
    let subtitleColor: Color
    
    var body: some View {
        HStack {
            Text("Word count:")
                .foregroundColor(subtitleColor)

            Text("\(wordCount)")
                .foregroundColor(
                    isBelowMinimum ? .red : textColor
                )

            if writingMode == .dailyHabit {
                // Show minimum for Daily Habit mode
                Text("(min: \(minimumWordCount))")
                    .foregroundColor(isBelowMinimum ? .red : subtitleColor)
                    .font(.caption)
            }
        }
        .font(.caption)
    }
}

// MARK: - Optimized TextEditor

struct OptimizedTextEditor: UIViewRepresentable {
    @Binding var text: String

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.font = UIFont.preferredFont(forTextStyle: .body)
        textView.backgroundColor = .clear
        textView.delegate = context.coordinator
        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        // Only update if text has changed to avoid cursor jumping
        if uiView.text != text {
            uiView.text = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UITextViewDelegate {
        var parent: OptimizedTextEditor

        init(_ parent: OptimizedTextEditor) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }
    }
}

// MARK: - Genre Selector View
struct GenreSelectorView: View {
    @EnvironmentObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    let onGenreSelected: (PromptGenre) -> Void
    @State private var isExpanded = false
    var hasStartedWriting: Bool = false
    var isEditing: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Writing Style")
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                
                if hasStartedWriting {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle.opacity(0.7))
                }
            }
            
            DisclosureGroup(
                isExpanded: $isExpanded,
                content: {
                    if hasStartedWriting {
                        Text(isEditing 
                             ? "You can't change the writing style when editing an entry."
                             : "You can't change the writing style once you've started writing.")
                            .font(.caption)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                            .padding(.top, 8)
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(PromptGenre.allCases, id: \.self) { genre in
                                Button(action: {
                                    onGenreSelected(genre)
                                    isExpanded = false
                                }) {
                                    HStack {
                                        Text(genre.rawValue)
                                            .font(.body)
                                            .foregroundColor(themeManager.currentTheme.text)
                                        
                                        // Add indicator for AI-generated genres
                                        if let (symbol, description) = genre.getGenreSymbol(isConnected: networkMonitor.isConnected) {
                                            Text(symbol)
                                                .font(.caption)
                                                .padding(.leading, 4)
                                                .help(description)
                                        }
                                        
                                        Spacer()
                                        
                                        if viewModel.selectedGenre == genre {
                                            Image(systemName: "checkmark")
                                                .foregroundColor(themeManager.currentTheme.accent)
                                        }
                                    }
                                    .padding(.vertical, 8)
                                }
                                .buttonStyle(PlainButtonStyle())
                                
                                if genre != PromptGenre.allCases.last {
                                    Divider()
                                        .background(themeManager.currentTheme.subtitle.opacity(0.3))
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                },
                label: {
                    HStack {
                        Text(viewModel.selectedGenre.rawValue)
                            .font(.body)
                            .foregroundColor(themeManager.currentTheme.text)
                        
                        // Add indicator in selected genre display
                        if let (symbol, description) = viewModel.selectedGenre.getGenreSymbol(isConnected: networkMonitor.isConnected) {
                            Text(symbol)
                                .font(.caption)
                                .padding(.leading, 2)
                                .help(description)
                        }
                        
                        Spacer()
                    }
                }
            )
            .disabled(hasStartedWriting)
            .padding()
            .background(themeManager.currentTheme.callout.opacity(0.3))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(hasStartedWriting ? themeManager.currentTheme.subtitle.opacity(0.3) : themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Preview

#Preview {
    WritingView(editingEntry: nil)
        .environmentObject(ThemeManager.shared)
        .environmentObject(WritingViewModel())
}
