import SwiftUI

struct EntriesList: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    let searchText: String
    let selectedFilter: EntryFilter
    let isLoading: Bool
    @Binding var isViewingEntry: Bool
    
    var body: some View {
        List {
            if isLoading {
                LoadingSkeletons()
            } else if filteredEntries.isEmpty {
                EmptyListPlaceholder()
            } else {
                ForEach(groupedEntries.keys.sorted(), id: \.self) { month in
                    Section {
                        ForEach(groupedEntries[month] ?? []) { entry in
                            // Use ZStack to layer invisible NavigationLink under EntryRowView
                            ZStack {
                                NavigationLink(destination: EntryDetailView(entry: entry, viewModel: viewModel)
                                        .onAppear { isViewingEntry = true }
                                        .onDisappear { isViewingEntry = false }
                                ) {
                                    EmptyView()
                                }
                                .opacity(0.0) // Make the link invisible

                                EntryRowView(entry: entry)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                        }
                    } header: {
                        // Month header styled to match FavoritesView
                        MonthHeaderView(month: month)
                            .background(themeManager.currentTheme.background)
                            .listRowInsets(EdgeInsets())
                    }
                    .textCase(nil) // Prevent automatic uppercase
                    .listSectionSeparator(.hidden)
                    .listRowBackground(themeManager.currentTheme.background)
                }
            }
        }
        .background(themeManager.currentTheme.background)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .listStyle(.plain)
        .onAppear {
            // Set consistent header appearance
            UITableView.appearance().sectionHeaderTopPadding = 0
            
            // Match the FavoritesView styling
            if #available(iOS 15.0, *) {
                UITableViewHeaderFooterView.appearance().tintColor = UIColor(themeManager.currentTheme.background)
            }
        }
    }
    
    private var filteredEntries: [WritingEntry] {
        var entries = viewModel.entries
        
        switch selectedFilter {
        case .dailyHabit:
            entries = entries.filter { $0.writingMode == .dailyHabit }
        case .storyteller:
            entries = entries.filter { $0.writingMode == .storyteller }
        case .all:
            break
        }
        
        if !searchText.isEmpty {
            entries = entries.filter {
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.prompt.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return entries
    }
    
    private var groupedEntries: [String: [WritingEntry]] {
        Dictionary(grouping: filteredEntries) { entry in
            let formatter = DateFormatter()
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: entry.date)
        }
    }
}

// Extracted into a separate view for better styling control
struct MonthHeaderView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let month: String
    
    var body: some View {
        Text(month)
            .font(.headline)
            .foregroundColor(themeManager.currentTheme.title)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading)
            .padding(.vertical, 8)
            .listRowInsets(EdgeInsets())
            .background(themeManager.currentTheme.background)
    }
} 