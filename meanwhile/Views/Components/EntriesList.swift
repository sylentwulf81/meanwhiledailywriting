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
                ForEach(groupedEntries.keys.sorted().reversed(), id: \.self) { month in
                    Section(header: Text(month)
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.leading)
                        .padding(.top, 8)) {
                        ForEach(groupedEntries[month] ?? []) { entry in
                            NavigationLink(
                                destination: EntryDetailView(entry: entry, viewModel: viewModel)
                                    .onAppear { isViewingEntry = true }
                                    .onDisappear { isViewingEntry = false }
                            ) {
                                EntryRowView(entry: entry)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .listRowBackground(themeManager.currentTheme.background)
                        }
                    }
                    .listSectionSeparator(.hidden)
                    .listRowBackground(themeManager.currentTheme.background)
                }
            }
        }
        .background(themeManager.currentTheme.background)
        .scrollContentBackground(.hidden)
        .listStyle(PlainListStyle())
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