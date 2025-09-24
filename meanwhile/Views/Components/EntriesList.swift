import SwiftUI

struct EntriesList: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    let searchText: String
    let selectedFilter: EntryFilter
    let isLoading: Bool
    let isFavoritedOnly: Bool
    @State private var isRefreshing = false
    @State private var selectedEntry: WritingEntry?  // Use sheet presentation for entry details

    var body: some View {
        List {
            if isLoading {
                LoadingSkeletons()
            } else if filteredEntries.isEmpty {
                SmartEmptyStateView(
                    hasAnyEntries: !viewModel.entries.isEmpty,
                    hasActiveSearch: !searchText.isEmpty,
                    hasActiveFilter: selectedFilter != .all
                )
            } else {
                ForEach(sortedMonths, id: \.self) { month in
                    Section {
                        let entries = groupedEntries[month] ?? []
                        ForEach(entries.indices, id: \.self) { index in
                            let entry = entries[index]
                            EntryRowView(entry: entry)
                                .padding(.top, index == 0 ? 8 : 0)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                                .onTapGesture {
                                    selectedEntry = entry
                                }
                        }
                    } header: {
                        // Month header styled to match FavoritesView
                        MonthHeaderView(month: month)
                            .padding(.vertical, 4)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .listRowInsets(EdgeInsets())
                    }
                    .textCase(nil) // Prevent automatic uppercase
                    .listSectionSeparator(.hidden)
                    .listRowBackground(themeManager.currentTheme.background)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .listStyle(.plain)
        .refreshable {
            await refreshEntries()
        }
        // Use sheet presentation to match WritingView modal style
        .sheet(item: $selectedEntry) { entry in
            NavigationView {
                EntryDetailView(entry: entry, viewModel: viewModel)
                    .environmentObject(themeManager)
            }
        }
    }

    private func refreshEntries() async {
        isRefreshing = true

        do {
            // First try to sync with cloud if enabled
            if viewModel.useCloudSync {
                try await viewModel.syncWithCloud()
            }

            // Then refresh entries from local storage
            try await viewModel.refreshEntries()

            // Small delay to make the refresh animation visible
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5 second
        } catch {
            print("Error refreshing entries: \(error.localizedDescription)")
        }

        isRefreshing = false
    }

    private var filteredEntries: [WritingEntry] {
        var entries = viewModel.entries

        switch selectedFilter {
        case .dailyHabit:
            entries = entries.filter { $0.writingMode == .dailyHabit }
        case .storyteller:
            entries = entries.filter { $0.writingMode == .storyteller }
        case .freewriting:
            entries = entries.filter { $0.writingMode == .freewrite }
        case .all:
            break
        }

        if isFavoritedOnly {
            entries = entries.filter { $0.isFavorite }
        }

        if !searchText.isEmpty {
            entries = entries.filter {
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.prompt.localizedCaseInsensitiveContains(searchText)
            }
        }

        return entries
    }

    private var sortedMonths: [String] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        let dates = groupedEntries.keys.compactMap { formatter.date(from: $0) }
        let sortedDates = dates.sorted(by: { $0 > $1 })

        return sortedDates.map { formatter.string(from: $0) }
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
            .background(.ultraThinMaterial)
            .listRowInsets(EdgeInsets())
    }
}

// Extracted into a separate view for better styling control

// MARK: - Smart Empty State View
struct SmartEmptyStateView: View {
    @EnvironmentObject var themeManager: ThemeManager

    let hasAnyEntries: Bool
    let hasActiveSearch: Bool
    let hasActiveFilter: Bool

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: iconName)
                .font(.system(size: 48))
                .foregroundColor(themeManager.effectiveTheme.subtitle)

            Text(titleText)
                .font(.headline)
                .foregroundColor(themeManager.effectiveTheme.title)

            Text(subtitleText)
                .font(.subheadline)
                .foregroundColor(themeManager.effectiveTheme.subtitle)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .padding()
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private var iconName: String {
        if !hasAnyEntries {
            return "book.closed"
        } else if hasActiveSearch {
            return "doc.text.magnifyingglass"
        } else {
            return "line.3.horizontal.decrease.circle"
        }
    }

    private var titleText: String {
        if !hasAnyEntries {
            return "Welcome to Meanwhile!"
        } else if hasActiveSearch {
            return "No entries found"
        } else {
            return "No entries match your filter"
        }
    }

    private var subtitleText: String {
        if !hasAnyEntries {
            return "This is where your journal entries will appear.\nTap the New Entry button to start writing your first entry."
        } else if hasActiveSearch {
            return "Try changing your search terms to find what you're looking for."
        } else {
            return "Try selecting a different filter or view all entries."
        }
    }
}
