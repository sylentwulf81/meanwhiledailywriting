import SwiftUI

struct ContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel()
    @State private var showingWritingView = false
    @State private var showingAlreadyWrittenAlert = false
    @State private var selectedTab = 0 // To keep track of the selected tab
    
    init() {
        // sets title font
        if let customFont = UIFont(name: "OldStandardTT-Bold", size: 20) {
            UINavigationBar.appearance().largeTitleTextAttributes = [.font: customFont]
        }
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Home Tab
            NavigationStack {
                VStack {
                    if viewModel.entries.isEmpty {
                        // Only show guidance text if there are no entries
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Welcome to **Meanwhile**, your daily writing habit app.")
                            Text("To start writing, tap the pencil at the bottom of the screen. You can start right away, or you can exlore the app before settling in to your first session.")
                            Text("If you'd like to set a minimum word count or change your maximum word count, tap on the Settings tab.")
                        }
                        .padding(.all)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    
                    List {
                        if viewModel.entries.isEmpty {
                            // Empty state - this creates the proper List appearance even when empty
                            Text("No entries yet")
                                .foregroundColor(.clear)
                                .listRowBackground(Color.clear)
                        } else {
                            // Only show entries if they exist
                            ForEach(viewModel.entries) { entry in
                                NavigationLink(destination: EntryDetailView(entry: entry)) {
                                    VStack(alignment: .leading) {
                                        Text(entry.date.formatted(date: .long, time: .omitted))
                                            .font(.headline)
                                        Text(entry.prompt)
                                            .lineLimit(1)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                }
                .navigationBarTitle(Text("Meanwhile..."))
            }
            .tabItem {
                Label("Home", systemImage: "house")
            }
            .tag(0)
            
            // Favorites Tab
            NavigationStack {
                FavoritesView(viewModel: viewModel)
            }
            .tabItem {
                Label("Favorites", systemImage: "star")
            }
            .tag(1)
            
            // The centered "Write" button is not a real tab, it's just a placeholder
            // for the custom center button
            Color.clear
                .tabItem {
                    Label("", systemImage: "")
                }
                .tag(2)
            
            // Social Tab (placeholder for future implementation)
            NavigationStack {
                // Styled to match the Favorites placeholder
                VStack {
                    Text("Social Coming Soon")
                        .font(.title2)
                        .padding(.bottom, 4)
                    
                    Text("This tab will enable social features and sharing once implemented.")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
                .navigationBarTitle("Social")
            }
            .tabItem {
                Label("Social", systemImage: "person.2")
            }
            .tag(3)
            
            // Settings Tab
            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
            .tag(4)
        }
        .overlay(
            // Custom centered writing button - only visible on home tab
            Group {
                if selectedTab == 0 {
                    VStack {
                        Spacer()
                        Button {
                            if viewModel.hasWrittenToday {
                                showingAlreadyWrittenAlert = true
                            } else {
                                showingWritingView = true
                            }
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.accentColor)
                                    .frame(width: 50, height: 44)
                                    .shadow(radius: 2)
                                
                                Image(systemName: "pencil.line")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                            }
                        }
                        .offset(y: -15) // Less elevated above the tab bar
                        
                        // Add some padding at the bottom to avoid obscuring the tab bar
                        Rectangle()
                            .fill(Color.clear)
                            .frame(height: 15)
                    }
                    .transition(.opacity) // Smooth fade when appearing/disappearing
                    .animation(.easeInOut, value: selectedTab)
                }
            }
        )
        .alert("Already Written", isPresented: $showingAlreadyWrittenAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You've already written your entry for today.\nI'll see you again in 24 hours.")
        }
        .sheet(isPresented: $showingWritingView) {
            WritingView(viewModel: viewModel)
        }
    }
}

struct FavoritesView: View {
    @ObservedObject var viewModel: WritingViewModel
    
    var body: some View {
        // Temporary placeholder until favorites logic is implemented
        VStack {
            Text("Favorites Coming Soon")
                .font(.title2)
                .padding(.bottom, 4)
            
            Text("This tab will show your favorite entries once the feature is implemented.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
        .navigationBarTitle("Favorites")
        
        /* Commented out until favorites logic is implemented
        List {
            if let favoritedEntries = viewModel.entries.filter({ $0.isFavorite }) {
                if favoritedEntries.isEmpty {
                    Text("No favorite entries yet.\nMark entries as favorites to see them here.")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                        .frame(maxWidth: .infinity)
                } else {
                    ForEach(favoritedEntries) { entry in
                        NavigationLink(destination: EntryDetailView(entry: entry)) {
                            VStack(alignment: .leading) {
                                Text(entry.date.formatted(date: .long, time: .omitted))
                                    .font(.headline)
                                Text(entry.prompt)
                                    .lineLimit(1)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
        }
        */
    }
}

extension View {
    func applyTheme() -> some View {
        let selectedTheme = UserDefaults.standard.integer(forKey: "selectedTheme")
        
        return self.preferredColorScheme(
            selectedTheme == 0 ? nil :    // System default
            selectedTheme == 1 ? .light : // Light mode
            .dark                         // Dark mode
        )
    }
}

struct MainAppView: View {
    var body: some View {
        ContentView()
            .applyTheme() // Apply the user's theme preference
    }
}

#Preview {
    ContentView()
        .environmentObject(ThemeManager())
}
