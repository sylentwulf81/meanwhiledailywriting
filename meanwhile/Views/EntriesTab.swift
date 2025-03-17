import SwiftUI

struct EntriesTab: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isLoading: Bool
    @Binding var isViewingEntry: Bool
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Entries".localized)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.currentTheme.title)
                    .padding(.horizontal)
                    .padding(.top)
                
                if viewModel.entries.isEmpty && !isLoading {
                    WelcomeView()
                }
                
                SearchFilterBar(
                    searchText: $searchText,
                    selectedFilter: $selectedFilter,
                    isVisible: !viewModel.entries.isEmpty
                )
                
                EntriesList(
                    viewModel: viewModel,
                    searchText: searchText,
                    selectedFilter: selectedFilter,
                    isLoading: isLoading,
                    isViewingEntry: $isViewingEntry
                )
            }
        }
    }
}

// MARK: - Welcome View
struct WelcomeView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Welcome to Meanwhile!")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(themeManager.currentTheme.title)
            
            Text("This is where your journal entries will appear.\nTap the button below to start writing.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .padding(.horizontal)
        }
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
        .background(themeManager.currentTheme.background)
    }
}

