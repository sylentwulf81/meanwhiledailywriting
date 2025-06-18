import SwiftUI
import Foundation

struct ContentView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel()
    
    @State private var searchText: String = ""
    @State private var selectedFilter: EntryFilter = .all
    @State private var isLoading: Bool = false

    var body: some View {
        TabView {
            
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

            NavigationStack {
                GuidesView()
                    .environmentObject(themeManager)
                    .navigationTitle("Writing Guides")
            }
            .tabItem {
                Image(systemName: "character.book.closed")
                Text("Guides")
            }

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

            SettingsView()
                .environmentObject(themeManager)
                .environmentObject(viewModel)
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
        }
        .accentColor(themeManager.effectiveTheme.accent)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.all)
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
#endif

