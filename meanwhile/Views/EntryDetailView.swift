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
            .foregroundColor(.white)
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
            return themeManager.currentTheme.accent
        case .storyteller:
            return .orange
        case .freewrite:
            return .purple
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
            .foregroundColor(themeManager.currentTheme.text)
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
            return themeManager.currentTheme.accent
        case .storyteller:
            return .orange
        case .freewrite:
            return .purple
        }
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
            Button(action: {
                print("Delete button tapped")
                showDeleteAlert = true
            }) {
                ActionButtonContent(
                    imageName: "trash",
                    text: "Delete",
                    color: .red
                )
                .environmentObject(themeManager)
            }
            
            Button(action: {
                print("Share button tapped")
                isSharePresented = true
            }) {
                ActionButtonContent(
                    imageName: "square.and.arrow.up",
                    text: "Share",
                    color: themeManager.currentTheme.accent
                )
                .environmentObject(themeManager)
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
                .environmentObject(themeManager)
            }
        }
    }
}

// MARK: - Action Button Content
private struct ActionButtonContent: View {
    let imageName: String
    let text: String
    let color: Color
    
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: imageName)
                .frame(height: 22)
                .foregroundColor(color)
            Text(text)
                .foregroundColor(color)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(themeManager.currentTheme.background)
                .overlay(
                    Capsule()
                        .stroke(themeManager.currentTheme.accent, lineWidth: 1)
                )
        )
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
        let a = ZStack {
            themeManager.effectiveTheme.background
            
            VStack(alignment: .leading, spacing: 0) {
                DragIndicatorBar()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        EntryHeaderView(entry: entry)
                        EntryPromptSection(prompt: entry.prompt)
                        ContentSectionView(entry: entry)
                        EntryWordCount(entry: entry, count: recalculatedWordCount)
                        
                        Spacer(minLength: 32)
                    }
                    .padding(.top, 24)
                    .padding(.horizontal)
                    .padding(.bottom, 32)
                }
            }
            
            VStack {
                Spacer()
                ActionButtonsView(
                    entry: entry,
                    isFavorite: $isFavorite,
                    isSharePresented: $isSharePresented,
                    showDeleteAlert: $showDeleteAlert
                )
                .environmentObject(themeManager)
                .environmentObject(viewModel)
                .padding(.bottom, 24)
            }
        }
        .toolbar {
            if showEditButton {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Edit") {
                        viewModel.setEditingEntry(entry)
                        showEditView = true
                    }
                }
            }
        }
        .edgesIgnoringSafeArea(.bottom)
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

        if #available(iOS 26.0, *) {
            a.fullScreenCover(isPresented: $showEditView) {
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
        } else {
            a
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

