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
            
            EntriesView(
                searchText: $searchText,
                selectedFilter: $selectedFilter,
                isLoading: $isLoading
            )
            .environmentObject(themeManager)
            .environmentObject(viewModel)
            .tabItem {
                Image(systemName: "book")
                Text("Journal")
            }
            
            FavoritesView()
                .environmentObject(themeManager)
                .environmentObject(viewModel)
                .tabItem {
                    Image(systemName: "star")
                    Text("Collection")
                }

            GuidesView()
                .environmentObject(themeManager)
                .tabItem {
                    Image(systemName: "character.book.closed")
                    Text("Guides")
                }

            UserProgressView()
                .environmentObject(themeManager)
                .environmentObject(viewModel)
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

