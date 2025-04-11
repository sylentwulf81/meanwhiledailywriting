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

    // Default initializer with no parameters for SwiftUI navigation
    init() {
        self.editingEntry = nil
    }
    
    // Optional initializer for when editing an entry
    init(editingEntry: WritingEntry? = nil) {
        self.editingEntry = editingEntry
    }

    var body: some View {
        ZStack {
            themeManager.currentTheme.background
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 0) {
                // --- Fixed Header --- 
                WritingHeaderView(
                    prompt: prompt, // Pass non-binding prompt state
                    isAIGenerated: viewModel.isCurrentPromptAIGenerated
                )
                
                // --- Scrolling Content --- 
                ScrollView {
                    WritingScrollContentView(
                        content: $content,
                        prompt: $prompt, // Pass Binding for prompt
                        isLoadingPrompt: $isLoadingPrompt,
                        writingMode: writingMode,
                        editingEntry: editingEntry,
                        minimumWordCountValue: minimumWordCountValue,
                        isBelowMinimumWordCount: isBelowMinimumWordCount,
                        isAboveMaximumWordCount: isAboveMaximumWordCount,
                        wordCount: wordCount,
                        textEditorBackground: textEditorBackground,
                        tagBackgroundColor: tagBackgroundColor,
                        tagTextColor: tagTextColor,
                        draftPromptKey: draftPromptKey
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity) 
            }
        }
        // Modifiers attached to the ZStack (outermost container)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                // Custom Back/Cancel Button
                Button { 
                    if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        clearDraftAndDismiss() // Dismiss immediately if no content
                    } else {
                        showingCancelConfirmation = true // Show confirmation alert
                    }
                } label: {
                    // Mimic standard back button appearance (or use Text("Cancel"))
                    HStack {
                        Image(systemName: "chevron.backward") 
                        Text("Journal") // Or get dynamically if possible/needed
                    }
                    .foregroundColor(themeManager.currentTheme.accent) // Use theme color
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                saveButton // Keep the save button
            }
        }
        .navigationBarBackButtonHidden(true) // Hide the default back button
        .alert(editingEntry != nil ? "Confirm Update" : "Confirm Save", isPresented: $showingConfirmation) {
            // Save/Update Alert Buttons
            Button("Cancel", role: .cancel) { }
            Button(editingEntry != nil ? "Update" : "Save", role: .none) {
                 if let entry = editingEntry {
                     Task {
                         do {
                             _ = try await viewModel.updateEntry(entry: entry, newContent: content)
                             await MainActor.run { clearDraftAndDismiss() }
                         } catch {
                             print("Error updating entry: \(error.localizedDescription)")
                         }
                     }
                 } else {
                     Task {
                         do {
                             _ = try await viewModel.saveEntry(prompt: prompt, content: content)
                             await MainActor.run { clearDraftAndDismiss() }
                         } catch {
                             print("Error saving entry: \(error.localizedDescription)")
                         }
                     }
                 }
            }
        } message: { // Ensure message is correctly placed for the *first* alert
            saveConfirmationMessage 
        }
        .alert("Discard Writing?", isPresented: $showingCancelConfirmation) {
            // Discard Alert Buttons
            Button("Keep Writing", role: .cancel) { }
            Button("Discard", role: .destructive) {
                clearDraftAndDismiss()
            }
        } message: { // Ensure message is correctly placed for the *second* alert
            Text("Are you sure you want to discard your writing? Your progress will be lost.")
        }
        .preferredColorScheme(themeManager.currentTheme.preferredColorScheme)
        .onAppear {
            updateThemeColors()
            loadInitialData()
            sessionStartTime = Date()
            configureNavigationBar()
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
        // NOTE: .navigationTitle etc. are NOT set here
    }
    
    // MARK: - Extracted Views
    
    private var saveButton: some View {
        Button(editingEntry != nil ? "Update" : "Save") {
            showingConfirmation = true
        }
        .disabled(isSaveDisabled)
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

    // Add a new private function to configure navigation bar elements if needed
    private func configureNavigationBar() {
        // Example: Customize back button or title appearance if necessary
        // Since .toolbar is removed, actions like Save/Cancel need to be added
        // to the parent view or handled differently (e.g., a floating save button)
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
    // let isStorytellerMode: Bool // No longer needed here
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        // The label was removed from here as it's now above this view
        // VStack(alignment: .leading, spacing: 8) { ... }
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

// MARK: - Expandable Prompt Card View

struct ExpandablePromptCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let prompt: String
    let isAIGenerated: Bool
    @State private var isExpanded: Bool = false // Internal state for expansion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(isExpanded ? "Prompt" : "Show Prompt")
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                
                if !isExpanded && isAIGenerated {
                     Image(systemName: "sparkles")
                        .foregroundColor(themeManager.currentTheme.accent)
                        .font(.caption)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle()) // Make the whole HStack tappable
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            }
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                    HStack {
                         Text(prompt)
                            .font(.body)
                            .foregroundColor(themeManager.currentTheme.text)
                            .fixedSize(horizontal: false, vertical: true) // Allow text wrap
                        Spacer() // Push text to leading edge
                    }
                    if isAIGenerated {
                        HStack {
                            Spacer()
                             Image(systemName: "sparkles")
                                .foregroundColor(themeManager.currentTheme.accent)
                                .font(.caption)
                            Text("AI Generated")
                                .font(.caption)
                                .foregroundColor(themeManager.currentTheme.subtitle)
                         }
                     }
                 }
                .padding(.bottom, 12)
                .transition(.opacity.combined(with: .move(edge: .top))) // Smooth transition
            }
        }
        .padding(.horizontal)
        .background(themeManager.currentTheme.callout.opacity(0.3))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Writing Header (Fixed)

struct WritingHeaderView: View {
    // Use let for prompt as the card doesn't modify it directly
    let prompt: String 
    let isAIGenerated: Bool

    var body: some View {
        ExpandablePromptCardView(
            prompt: prompt, // Pass the String value
            isAIGenerated: isAIGenerated
        )
        .padding(.horizontal) 
        .padding(.top) 
        .padding(.bottom, 8) 
    }
}

// MARK: - Scrollable Content

struct WritingScrollContentView: View {
    @EnvironmentObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    
    // Bindings and State needed for the scrollable content
    @Binding var content: String
    @Binding var prompt: String // Needed for genre change -> prompt update
    @Binding var isLoadingPrompt: Bool // Needed for genre change
    let writingMode: WritingEntry.WritingMode
    let editingEntry: WritingEntry? // Pass optional editing entry
    let minimumWordCountValue: Int
    let isBelowMinimumWordCount: Bool
    let isAboveMaximumWordCount: Bool // Keep for consistency, even if always false
    let wordCount: Int
    let textEditorBackground: Color
    let tagBackgroundColor: Color
    let tagTextColor: Color
    let draftPromptKey: String // Pass key if needed for genre change logic

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Genre Selector moved inside ScrollView
            GenreSelectorView(
                onGenreSelected: { newGenre in
                    isLoadingPrompt = true
                    Task {
                        do {
                            let newPrompt = try await viewModel.changeGenreAndWait(newGenre)
                            await MainActor.run {
                                prompt = newPrompt // Update the bound prompt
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
            
            // Combine "Your Writing" label and Word Count
            HStack {
                Text(writingMode == .storyteller ? "Your Story" : "Your Writing")
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                Spacer()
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
            
            WritingTextEditorView(
                content: $content,
                backgroundColor: textEditorBackground,
                textColor: themeManager.currentTheme.text,
                subtitleColor: themeManager.currentTheme.subtitle // Passed but unused now
            )
        }
        .padding(.horizontal) // Add horizontal padding to scroll content
        .padding(.vertical) // Add vertical padding to scroll content
    }
}

// MARK: - Preview

#Preview {
    // Wrap in NavigationView for preview context
    NavigationView {
        WritingView(editingEntry: nil)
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
