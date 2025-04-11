import SwiftUI

// Define destination type
struct WritingDestination: Hashable, Identifiable {
    var id = UUID()
}

struct EntriesTab: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @EnvironmentObject var navigationManager: NavigationManager
    
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isLoading: Bool
    @Binding var isViewingEntry: Bool
    @State private var isRefreshing = false
    
    var body: some View {
        NavigationStack(path: Binding(
            get: { navigationManager.paths[0] ?? NavigationPath() },
            set: { navigationManager.paths[0] = $0 }
        )) {
            ZStack {
                themeManager.effectiveTheme.background
                    .ignoresSafeArea()
                
                Group {
                    if viewModel.entries.isEmpty {
                        WelcomeView()
                    } else {
                        VStack(spacing: 0) {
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
                            .padding(.top, 8)
                        }
                    }
                }
                .navigationTitle("Journal")
                .navigationBarTitleDisplayMode(.large)
            }
        }
        .onAppear {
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

