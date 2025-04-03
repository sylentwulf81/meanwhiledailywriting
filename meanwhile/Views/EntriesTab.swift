import SwiftUI

struct EntriesTab: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isLoading: Bool
    @Binding var isViewingEntry: Bool
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                // Title in same position/style as Collection view
                Text("Journal")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.currentTheme.title)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top)
                    .background(themeManager.currentTheme.background)
                
                // Content area
                if viewModel.entries.isEmpty && !isLoading {
                    WelcomeView()
                } else {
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
                    .padding(.bottom, 16)
                }
            }
            .background(themeManager.currentTheme.background)
            .navigationBarHidden(true)
            .onAppear {
                // Ensure loading state is eventually reset
                if isLoading {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        isLoading = false
                    }
                }
            }
        }
    }
}

// MARK: - Welcome View
struct WelcomeView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Welcome to Meanwhile!")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(themeManager.currentTheme.title)
            
            Text("This is where your journal entries will appear.\nTap the button below to start writing.")
                .font(.system(size: 16))
                .multilineTextAlignment(.center)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .padding(.horizontal)
        }
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
        .background(themeManager.currentTheme.background)
    }
}

