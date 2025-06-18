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
            
            // Floating Action Button
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: {
                        showNewWritingView = true
                    }) {
                        Image(systemName: "pencil.and.scribble")
                            .font(.title2)
                            .foregroundColor(.white)
                            .frame(width: 56, height: 56)
                            .background(themeManager.currentTheme.accent)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 60) // Account for tab bar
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
