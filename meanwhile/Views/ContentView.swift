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
    @State private var showModeSelection = false
    @State private var selectedWritingMode: WritingEntry.WritingMode = .dailyHabit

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
                
                NavigationStack {
                    SettingsView()
                        .environmentObject(themeManager)
                        .environmentObject(viewModel)
                        .navigationTitle("Settings")
                }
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
                NavigationStack {
                    WritingView(onSave: { newEntry in
                        Task {
                            try await viewModel.addEntry(newEntry)
                        }
                    })
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)
                    .onAppear {
                        // Set the writing mode for this session
                        UserDefaults.standard.set(selectedWritingMode.rawValue, forKey: "writingMode")
                    }
                    .onDisappear {
                        // Reset to default mode after closing
                        UserDefaults.standard.set(WritingEntry.WritingMode.dailyHabit.rawValue, forKey: "writingMode")
                    }
                }
            }

            // Show the floating button only on the Journal tab, with fade transition
            if selectedTab == 0 {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            showModeSelection = true
                        } label: {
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
                        .confirmationDialog("Select Writing Mode", isPresented: $showModeSelection, titleVisibility: .visible) {
                            Button(viewModel.hasWrittenToday ? "Daily Habit ✓" : "Daily Habit") {
                                selectedWritingMode = .dailyHabit
                                showNewWritingView = true
                            }
                            .disabled(viewModel.hasWrittenToday)
                            
                            Button("Storyteller") {
                                selectedWritingMode = .storyteller
                                showNewWritingView = true
                            }
                            
                            Button("Freewrite") {
                                selectedWritingMode = .freewrite
                                showNewWritingView = true
                            }
                            
                            Button("Cancel", role: .cancel) {}
                        } message: {
                            if viewModel.hasWrittenToday {
                                Text("You've already completed your daily habit for today. Try Storyteller or Freewrite mode instead!")
                            }
                        }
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
