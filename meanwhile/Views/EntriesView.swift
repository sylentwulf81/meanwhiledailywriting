import SwiftUI
import Combine

struct EntriesView: View {
    @EnvironmentObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isLoading: Bool
    @State private var isFavoritedOnly: Bool = false
    
    var body: some View {
        ZStack {
            themeManager.effectiveTheme.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                SearchFilterBar(
                    searchText: $searchText,
                    selectedFilter: $selectedFilter,
                    isFavoritedOnly: $isFavoritedOnly,
                    isVisible: !viewModel.entries.isEmpty
                )
                
                EntriesList(
                    viewModel: viewModel,
                    searchText: searchText,
                    selectedFilter: selectedFilter,
                    isLoading: isLoading,
                    isFavoritedOnly: isFavoritedOnly
                )
                .padding(.top, 8)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("EntriesShouldRefresh"))) { _ in
            Task {
                await refreshEntries()
            }
        }
    }
    
    private func refreshEntries() async {
        isLoading = true
        do {
            if viewModel.useCloudSync {
                try await viewModel.syncWithCloud()
            }
            try await viewModel.refreshEntries()
        } catch {
            print("Error refreshing entries: \(error)")
        }
        isLoading = false
    }
}
