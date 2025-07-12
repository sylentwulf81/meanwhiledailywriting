import SwiftUI

// This view is now intended to be used as a root screen, such as via .navigationDestination or as the direct window root.
// It should no longer be embedded as a child of another navigation stack or presented within a partial modal.

// MARK: - Drag Indicator Bar
private struct DragIndicatorBar: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(Color.secondary.opacity(0.35))
            .frame(width: 40, height: 6)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Entry Header View
private struct EntryHeaderView: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        HStack {
            Text(entry.date.formatted(date: .long, time: .omitted))
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
            
            Spacer()
            
            WritingModeTag(entry: entry)
                .fixedSize()
        }
        .padding(.bottom, 8)
    }
}

// MARK: - Writing Mode Tag
private struct WritingModeTag: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Text(entry.writingModeDisplayName())
            .font(.subheadline.weight(.semibold))
            .foregroundColor(textColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(modeColor)
            )
    }
    
    private var modeColor: Color {
        switch entry.writingMode {
        case .dailyHabit:
            return Color(hex: "#084708") // Static green for Daily Habit
        case .storyteller:
            return .orange
        case .freewrite:
            return .purple
        }
    }
    
    private var textColor: Color {
        switch entry.writingMode {
        case .dailyHabit:
            return .white // Always white text for Daily Habit
        default:
            return themeManager.currentTheme.text
        }
    }
}

// MARK: - Entry Prompt Section
private struct EntryPromptSection: View {
    let prompt: String
    @EnvironmentObject var themeManager: ThemeManager 
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Prompt")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
            Text(prompt)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundColor(themeManager.currentTheme.text)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(themeManager.currentTheme.elementBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(themeManager.currentTheme.accent, lineWidth: 1)
                        )
                )
        }
    }
}

// MARK: - Entry Content Section
private struct ContentSectionView: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(entry.writingMode == .dailyHabit ? "Your Writing" : "Your Story")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
            Text(entry.content)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundColor(themeManager.currentTheme.text)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(themeManager.currentTheme.elementBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(themeManager.currentTheme.accent, lineWidth: 1)
                        )
                )
        }
    }
}

// MARK: - Entry Word Count
private struct EntryWordCount: View {
    let entry: WritingEntry
    let count: Int
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Text("Word count: \(count)")
            .foregroundColor(textColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(modeColor)
            )
    }
    
    private var modeColor: Color {
        switch entry.writingMode {
        case .dailyHabit:
            return Color(hex: "#084708") // Static green for Daily Habit
        case .storyteller:
            return .orange
        case .freewrite:
            return .purple
        }
    }
    
    private var textColor: Color {
        switch entry.writingMode {
        case .dailyHabit:
            return .white // Always white text for Daily Habit
        default:
            return themeManager.currentTheme.text
        }
    }
}

// MARK: - Floating Action Toolbar
private struct FloatingActionToolbar: View {
    let entry: WritingEntry
    @Binding var isFavorite: Bool
    @Binding var isSharePresented: Bool
    @Binding var showDeleteAlert: Bool
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    var body: some View {
        HStack(spacing: 0) {
            // Delete button
            Button(action: {
                print("Delete button tapped")
                showDeleteAlert = true
            }) {
                Image(systemName: "trash")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.red)
                    .frame(width: 44, height: 44)
            }
            
            // Divider
            Rectangle()
                .fill(themeManager.currentTheme.subtitle.opacity(0.2))
                .frame(width: 1, height: 24)
            
            // Share button
            Button(action: {
                print("Share button tapped")
                isSharePresented = true
            }) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(themeManager.currentTheme.accent)
                    .frame(width: 44, height: 44)
            }
            
            // Divider
            Rectangle()
                .fill(themeManager.currentTheme.subtitle.opacity(0.2))
                .frame(width: 1, height: 24)
            
            // Favorite button
            Button(action: {
                Task {
                    do {
                        try await viewModel.toggleFavorite(for: entry)
                        isFavorite.toggle()
                    } catch {
                        print("Error toggling favorite: \(error)")
                    }
                }
            }) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(isFavorite ? .yellow : themeManager.currentTheme.subtitle)
                    .frame(width: 44, height: 44)
            }
        }
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .stroke(themeManager.currentTheme.accent.opacity(0.2), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
    }
}

// MARK: - Main Entry Detail View
struct EntryDetailView: View {
    @StateObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    
    var entry: WritingEntry
    
    @State private var isFavorite: Bool
    @State private var isSharePresented = false
    @State private var showDeleteAlert = false
    @State private var showEditButton = false
    @State private var showEditView = false
    
    private var recalculatedWordCount: Int {
        entry.content.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
    }
    
    init(entry: WritingEntry, viewModel: WritingViewModel) {
        self.entry = entry
        _viewModel = StateObject(wrappedValue: viewModel)
        _isFavorite = State(initialValue: entry.isFavorite)
        _showEditButton = State(initialValue: entry.canEdit())
    }
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            themeManager.effectiveTheme.background
            
            VStack(alignment: .leading, spacing: 0) {
                // Mac-specific: Close button in top right, matching Milestone modal
                #if os(macOS) || targetEnvironment(macCatalyst)
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(themeManager.currentTheme.subtitle.opacity(0.6))
                            .background(Circle().fill(themeManager.currentTheme.background.opacity(0.6)))
                    }
                    .padding()
                }
                .padding(.top, 12)
                #endif
                
                // Remove handlebar (drag indicator) for Mac
                #if !(os(macOS) || targetEnvironment(macCatalyst))
                DragIndicatorBar()
                #endif
                
                VStack(alignment: .leading, spacing: 12) {
                    EntryHeaderView(entry: entry)
                    EntryPromptSection(prompt: entry.prompt)
                    ContentSectionView(entry: entry)
                    // Move Word Count pill to the right
                    HStack {
                        Spacer()
                        EntryWordCount(entry: entry, count: recalculatedWordCount)
                    }
                    Spacer(minLength: 32)
                }
                .padding(.top, 24)
                .padding(.horizontal)
                .padding(.bottom, 32)
                
                #if os(macOS) || targetEnvironment(macCatalyst)
                // Mac: Control bar as bottom row
                HStack(spacing: 24) {
                    Button(action: { showDeleteAlert = true }) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                    Button(action: { isSharePresented = true }) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(themeManager.currentTheme.accent)
                    }
                    Button(action: { isFavorite.toggle(); Task { try? await viewModel.toggleFavorite(for: entry) } }) {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                            .foregroundColor(isFavorite ? .yellow : themeManager.currentTheme.subtitle)
                    }
                    if entry.canEdit() {
                        Button(action: {
                            viewModel.setEditingEntry(entry)
                            showEditView = true
                        }) {
                            Image(systemName: "pencil")
                                .foregroundColor(themeManager.currentTheme.accent)
                        }
                    }
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 16)
                #else
                // iOS: Floating control bar overlay
                Spacer()
                #endif
            }
        }
        #if !(os(macOS) || targetEnvironment(macCatalyst))
        // iOS: Floating control bar overlay
        .overlay(
            VStack {
                Spacer()
                HStack(spacing: 24) {
                    Button(action: { showDeleteAlert = true }) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                    Button(action: { isSharePresented = true }) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(themeManager.currentTheme.accent)
                    }
                    Button(action: { isFavorite.toggle(); Task { try? await viewModel.toggleFavorite(for: entry) } }) {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                            .foregroundColor(isFavorite ? .yellow : themeManager.currentTheme.subtitle)
                    }
                    if entry.canEdit() {
                        Button(action: {
                            viewModel.setEditingEntry(entry)
                            showEditView = true
                        }) {
                            Image(systemName: "pencil")
                                .foregroundColor(themeManager.currentTheme.accent)
                        }
                    }
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(themeManager.currentTheme.elementBackground)
                        .shadow(color: .black.opacity(0.12), radius: 12, y: 2)
                )
                .padding(.bottom, 24)
            }
        )
        #endif
        .sheet(isPresented: $isSharePresented) {
            let itemSource = EntryItemSource(
                title: "A 'meanwhile' entry from \(entry.date.formatted(date: .long, time: .omitted))",
                content: entry.content
            )
            ShareView(itemsToShare: [itemSource])
        }
        .alert("Delete Entry?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                print("Delete confirmed")
                deleteEntry()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this entry? This action cannot be undone.")
        }
        .fullScreenCover(isPresented: $showEditView) {
            if let editingEntry = viewModel.editingEntry {
                NavigationStack {
                    WritingView(
                        prompt: editingEntry.prompt,
                        content: editingEntry.content,
                        onSave: { updatedEntry in
                            Task {
                                try? await viewModel.updateEntry(entry: editingEntry, newContent: updatedEntry.content)
                                showEditView = false
                            }
                        }
                    )
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)
                }
            }
        }
    }
    
    private func deleteEntry() {
        print("deleteEntry started")
        Task {
            do {
                try await viewModel.deleteEntry(entry)
                dismiss()
                print("deleteEntry finished")
            } catch {
                print("Error deleting entry: \(error.localizedDescription)")
            }
        }
    }
}

