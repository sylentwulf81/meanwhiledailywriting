import SwiftUI
import Combine

struct EntriesView: View {
    @EnvironmentObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isLoading: Bool
    
    @State private var showNewWritingView = false
    
    var body: some View {
        ZStack {
            themeManager.effectiveTheme.background.ignoresSafeArea()
            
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
                    isLoading: isLoading
                )
                .padding(.top, 8)
            }
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: {
                        showNewWritingView = true
                    }) {
                        Image(systemName: "plus")
                            .font(.system(.title, design: .rounded, weight: .semibold))
                            .foregroundColor(themeManager.effectiveTheme.accent)
                            .padding()
                            .background(
                                Circle()
                                .fill(.ultraThinMaterial)
                            )
                            .shadow(color: themeManager.effectiveTheme.shadow, radius: 8, x: 0, y: 4)
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 10)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("EntriesShouldRefresh"))) { _ in
            Task {
                await refreshEntries()
            }
        }
        .sheet(isPresented: $showNewWritingView) {
            if #available(iOS 26.0, *) {
                NavigationStack {
                    WritingView(onSave: { newEntry in
                        Task {
                            try await viewModel.addEntry(newEntry)
                        }
                    })
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)
                }
            } else {
                // Fallback for earlier iOS versions
                Text("Writing feature requires iOS 26.0 or later")
                    .padding()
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
