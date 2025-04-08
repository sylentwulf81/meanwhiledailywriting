import SwiftUI

// Define destination type
struct WritingDestination: Hashable {}

struct EntriesTab: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isLoading: Bool
    @Binding var isViewingEntry: Bool
    @State private var isRefreshing = false
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                // Title with refresh button
                HStack {
                    Text("Journal")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)
                    
                    Spacer()
                    
                    Button(action: {
                        Task {
                            await refreshEntries()
                        }
                    }) {
                        Image(systemName: isRefreshing ? "arrow.triangle.2.circlepath.circle.fill" : "arrow.triangle.2.circlepath.circle")
                            .font(.system(size: 22))
                            .foregroundColor(themeManager.currentTheme.accent)
                            .opacity(isRefreshing ? 0.7 : 1.0)
                    }
                    .disabled(isRefreshing)
                    .buttonStyle(BorderlessButtonStyle())
                    .padding(.trailing, 8)
                }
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
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isRefreshing {
                        SwiftUI.ProgressView()
                    } else {
                        Button(action: { Task { await refreshEntries() } }) {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(themeManager.effectiveTheme.accent)
                        }
                    }
                }
            }
            .navigationDestination(for: WritingDestination.self) { _ in
                WritingView()
            }
            .onAppear {
                // Ensure loading state is eventually reset
                if isLoading {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        isLoading = false
                    }
                }
                
                // Refresh entries when view appears
                Task {
                    await refreshEntries()
                }
                
                isViewingEntry = false
            }
        }
    }
    
    private func refreshEntries() async {
        // Don't refresh if we're already refreshing or if we're viewing an entry
        guard !isRefreshing && !isViewingEntry else { return }
        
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

