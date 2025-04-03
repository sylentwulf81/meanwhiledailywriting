import SwiftUI

// MARK: - Entry Header View
private struct EntryHeaderView: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        HStack {
            Text(entry.date.formatted(date: .long, time: .omitted))
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Spacer()
            
            WritingModeTag(entry: entry)
        }
    }
}

// MARK: - Writing Mode Tag
private struct WritingModeTag: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Text(entry.writingModeDisplayName())
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                entry.writingMode == .dailyHabit
                    ? themeManager.currentTheme.accent.opacity(0.2)
                    : Color.orange.opacity(0.2)
            )
            .foregroundColor(
                entry.writingMode == .dailyHabit
                    ? themeManager.currentTheme.accent
                    : Color.orange
            )
            .cornerRadius(4)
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
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text(prompt)
                .font(.body)
                .foregroundColor(themeManager.currentTheme.text)
                .padding()
                .background(themeManager.currentTheme.callout)
                .cornerRadius(8)
        }
        .padding(.top)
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
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text(entry.content)
                .foregroundColor(themeManager.currentTheme.text)
                .padding()
                .background(themeManager.currentTheme.callout.opacity(0.5))
                .cornerRadius(8)
        }
        .padding(.top)
    }
}

// MARK: - Entry Word Count
private struct EntryWordCount: View {
    let count: Int
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Text("Word count: \(count)")
            .font(.caption)
            .foregroundColor(themeManager.currentTheme.subtitle)
            .padding(.top)
    }
}

// MARK: - Action Buttons
private struct ActionButtonsView: View {
    let entry: WritingEntry
    @Binding var isFavorite: Bool
    @Binding var isSharePresented: Bool
    @Binding var showDeleteAlert: Bool
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    var body: some View {
        HStack(spacing: 30) {
            Button(action: { showDeleteAlert = true }) {
                ActionButtonContent(
                    imageName: "trash",
                    text: "Delete",
                    color: .red
                )
            }
            
            Button(action: { isSharePresented = true }) {
                ActionButtonContent(
                    imageName: "square.and.arrow.up",
                    text: "Share",
                    color: themeManager.currentTheme.accent
                )
            }
            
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
                ActionButtonContent(
                    imageName: isFavorite ? "star.fill" : "star",
                    text: "Favorite",
                    color: isFavorite ? .yellow : themeManager.currentTheme.subtitle
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(themeManager.currentTheme.background.opacity(0.9))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Action Button Content
private struct ActionButtonContent: View {
    let imageName: String
    let text: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: imageName)
                .foregroundColor(color)
                .frame(height: 20)
            Text(text)
                .font(.caption)
                .foregroundColor(color)
        }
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
    
    init(entry: WritingEntry, viewModel: WritingViewModel) {
        self.entry = entry
        _viewModel = StateObject(wrappedValue: viewModel)
        _isFavorite = State(initialValue: entry.isFavorite)
        _showEditButton = State(initialValue: entry.canEdit())
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                EntryHeaderView(entry: entry)
                EntryPromptSection(prompt: entry.prompt)
                ContentSectionView(entry: entry)
                EntryWordCount(count: entry.wordCount)
                Spacer()
            }
            .padding()
        }
        .navigationTitle(entry.writingMode == .dailyHabit ? "Daily Entry" : "Story")
        .navigationBarTitleDisplayMode(.inline)
        .background(themeManager.currentTheme.background)
        .toolbar {
            if showEditButton {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Edit") {
                        viewModel.setEditingEntry(entry)
                        showEditView = true
                    }
                    .foregroundColor(themeManager.currentTheme.accent)
                }
            }
        }
        .sheet(isPresented: $showEditView) {
            if let editingEntry = viewModel.editingEntry {
                NavigationView {
                    WritingView(editingEntry: editingEntry)
                        .environmentObject(themeManager)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            ActionButtonsView(
                entry: entry,
                isFavorite: $isFavorite,
                isSharePresented: $isSharePresented,
                showDeleteAlert: $showDeleteAlert
            )
        }
        .sheet(isPresented: $isSharePresented) {
            ShareView(itemsToShare: [entry.content])
        }
        .alert("Delete Entry", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                deleteEntry()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this entry? This action cannot be undone.")
                .foregroundColor(themeManager.currentTheme.text)
        }
    }
    
    private func deleteEntry() {
        Task {
            do {
                try await viewModel.deleteEntry(entry)
                dismiss()
            } catch {
                print("Error deleting entry: \(error.localizedDescription)")
            }
        }
    }
}
