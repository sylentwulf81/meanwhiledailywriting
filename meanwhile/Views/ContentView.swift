import SwiftUI
import Foundation

struct ContentView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel()
    
    @State private var searchText: String = ""
    @State private var selectedFilter: EntryFilter = .all
    @State private var isLoading: Bool = false
    @State private var showNewWritingView = false
    @State private var selectedTab: Int = 0

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    EntriesView(
                        searchText: $searchText,
                        selectedFilter: $selectedFilter,
                        isLoading: $isLoading
                    )
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)
                    .navigationTitle("Journal")
                }
                .tabItem {
                    Image(systemName: "book")
                    Text("Journal")
                }
                .tag(0)
                
                NavigationStack {
                    CollectionView()
                        .environmentObject(themeManager)
                        .environmentObject(viewModel)
                        .navigationTitle("Collection")
                }
                .tabItem {
                    Image(systemName: "star")
                    Text("Collection")
                }
                .tag(1)
                
                NavigationStack {
                    GuidesView()
                        .environmentObject(themeManager)
                        .navigationTitle("Writing Guides")
                }
                .tabItem {
                    Image(systemName: "character.book.closed")
                    Text("Guides")
                }
                .tag(2)
                
                NavigationStack {
                    UserProgressView()
                        .environmentObject(themeManager)
                        .environmentObject(viewModel)
                        .navigationTitle("Writing Insights")
                }
                .tabItem {
                    Image(systemName: "chart.bar.xaxis")
                    Text("Insights")
                }
                .tag(3)
                
                SettingsView()
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)
                    .tabItem {
                        Image(systemName: "gearshape")
                        Text("Settings")
                    }
                    .tag(4)
            }
            .accentColor(themeManager.effectiveTheme.accent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(.all)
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
                } else if #available(iOS 0, *) {
                    // For iOS 18 and below (and all earlier OS)
                    NavigationStack {
                        LegacyWritingView(onSave: { newEntry in
                            Task {
                                try await viewModel.addEntry(newEntry)
                            }
                        })
                        .environmentObject(themeManager)
                        .environmentObject(viewModel)
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.yellow)
                        Text("Writing functionality is unavailable on this version of iOS.")
                            .multilineTextAlignment(.center)
                            .padding()
                        Button("Close") { showNewWritingView = false }
                    }
                    .padding()
                }
            }

            // Show the floating button only on the Journal tab, with fade transition
            if selectedTab == 0 {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(action: {
                            showNewWritingView = true
                        }) {
                            Label("New Writing", systemImage: "plus")
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                                .font(.headline)
                                .foregroundColor(themeManager.effectiveTheme.accent)
                        }
                        .background(.ultraThinMaterial, in: Capsule())
                        .shadow(radius: 10, y: 4)
                        .padding(.bottom, 56)
                        .padding(.trailing, 24)
                    }
                }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.25), value: selectedTab)
            }
        }
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
#endif
