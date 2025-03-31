import SwiftUI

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
                // Header with date and writing mode tag
                HStack {
                    Text(entry.date.formatted(date: .long, time: .omitted))
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                    
                    Spacer()
                    
                    // Writing mode tag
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
                
                // prompt section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Prompt")
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                    
                    Text(entry.prompt)
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding()
                        .background(themeManager.currentTheme.callout)
                        .cornerRadius(8)
                }
                .padding(.top)
                
                // content section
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
                
                // word count
                Text("Word count: \(entry.wordCount)")
                    .font(.caption)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .padding(.top)
                
                // spacer to push buttons to the bottom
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
                    WritingView(viewModel: viewModel, editingEntry: editingEntry)
                        .environmentObject(themeManager)
                }
            }
        }
        // conditional toolbar remove
        .safeAreaInset(edge: .bottom) {
            actionButtons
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
    
    // Separate function to handle async deletion
    private func deleteEntry() {
        Task {
            do {
                try await viewModel.deleteEntry(entry)
                dismiss() // return to previous page on action
            } catch {
                print("Error deleting entry: \(error.localizedDescription)")
            }
        }
    }
    
    // Toolbar positioned at bottom with action buttons
    private var actionButtons: some View {
        HStack(spacing: 30) {
            // delete Button
            Button(action: {
                showDeleteAlert = true
            }) {
                VStack(spacing: 4) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                        .frame(height: 20)
                    Text("Delete")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
            
            // share Button
            Button(action: {
                isSharePresented = true
            }) {
                VStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(themeManager.currentTheme.accent)
                        .frame(height: 20)
                    Text("Share")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.accent)
                }
            }
            
            // favorite Button
            Button(action: {
                Task {
                    do {
                        try await viewModel.toggleFavorite(for: entry)
                        isFavorite.toggle()
                    } catch {
                        // Handle the error appropriately
                        print("Error toggling favorite: \(error)")
                        // You might want to show an alert to the user here
                    }
                }
            }) {
                VStack(spacing: 4) {
                    Image(systemName: isFavorite ? "star.fill" : "star")
                        .foregroundColor(isFavorite ? .yellow : themeManager.currentTheme.subtitle)
                        .frame(height: 20)
                    Text("Favorite")
                        .font(.caption)
                        .foregroundColor(isFavorite ? .yellow : themeManager.currentTheme.subtitle)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(themeManager.currentTheme.background.opacity(0.9))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
        .padding(.horizontal, 16)
        .padding(.bottom, safeAreaInsets.bottom > 0 ? 8 : 16)
    }
    
    // Get safe area insets
    private var safeAreaInsets: EdgeInsets {
        let keyWindow = UIApplication.shared.connectedScenes
            .filter { $0.activationState == .foregroundActive }
            .map { $0 as? UIWindowScene }
            .compactMap { $0 }
            .first?.windows
            .filter { $0.isKeyWindow }
            .first
        
        return EdgeInsets(
            top: keyWindow?.safeAreaInsets.top ?? 0,
            leading: keyWindow?.safeAreaInsets.left ?? 0,
            bottom: keyWindow?.safeAreaInsets.bottom ?? 0,
            trailing: keyWindow?.safeAreaInsets.right ?? 0
        )
    }
}
