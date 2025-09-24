import SwiftUI
import Foundation

struct ContentView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @AppStorage("hasSeenWordCountTip") private var hasSeenWordCountTip = false
    
    @State private var searchText: String = ""
    @State private var selectedFilter: EntryFilter = .all
    @State private var isLoading: Bool = false
    @State private var showNewWritingView = false
    @State private var selectedTab: Int = 0
    @State private var showModeSelection = false
    @State private var selectedWritingMode: WritingEntry.WritingMode = .dailyHabit
    @State private var showValidationError = false
    @State private var validationErrorMessage = ""
    @State private var showWordCountTip = false
    @State private var deepLinkEntry: WritingEntry?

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
                    GuidesView()
                        .environmentObject(themeManager)
                        .navigationTitle("Writing Guides")
                }
                .tabItem {
                    Image(systemName: "character.book.closed")
                    Text("Guides")
                }
                .tag(1)
                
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
                .tag(2)
                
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
                .tag(3)
            }
            .accentColor(themeManager.effectiveTheme.accent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(.all)
            //.modifier(TabBarMinimizeBehaviorModifier()) // iOS 26+ only: Uncomment when iOS 26 is available
            .sheet(isPresented: $showNewWritingView) {
                NavigationStack {
                    WritingView(onSave: { newEntry in
                        Task {
                            do {
                                try await viewModel.addEntry(newEntry)
                            } catch let error as ValidationError {
                                await MainActor.run {
                                    validationErrorMessage = error.localizedDescription
                                    showValidationError = true
                                }
                            } catch {
                                print("Error saving entry: \(error)")
                            }
                        }
                    })
                    .environmentObject(themeManager)
                    .environmentObject(viewModel)
                    .onAppear {
                        // Set the writing mode for this session
                        UserDefaults.standard.set(selectedWritingMode.rawValue, forKey: "writingMode")
                        
                        // Show word count tip for existing users who haven't seen it
                        if !hasSeenWordCountTip && hasSeenOnboarding {
                            showWordCountTip = true
                        }
                    }
                    .onDisappear {
                        // Reset to default mode after closing
                        UserDefaults.standard.set(WritingEntry.WritingMode.dailyHabit.rawValue, forKey: "writingMode")
                    }
                }
            }
            .alert("Word Count Too Low", isPresented: $showValidationError) {
                Button("OK") { }
            } message: {
                Text(validationErrorMessage)
            }
            .sheet(isPresented: $showWordCountTip) {
                WordCountTipView {
                    hasSeenWordCountTip = true
                    showWordCountTip = false
                }
                .environmentObject(themeManager)
            }

            // New Writing button only appears on Journal tab
            if selectedTab == 0 {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            showModeSelection = true
                        } label: {
                            Label("New Entry", systemImage: "plus")
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                                .font(.headline)
                                .foregroundColor(themeManager.effectiveTheme.accent)
                                .background(
                                    Group {
                                        // Temporarily removed iOS 26 availability check for development
                                        Capsule()
                                            .fill(.ultraThinMaterial)
                                            .shadow(color: themeManager.effectiveTheme.accent.opacity(0.15), radius: 8, y: 2)
                                        //.glassEffect(.regular.interactive()) // iOS 26+ only: Uncomment when iOS 26 is available
                                    }
                                )
                        }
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
        .fullScreenCover(isPresented: .constant(!hasSeenOnboarding)) {
            OnboardingView()
        }
        // Listen for deep-linking notifications from AppDelegate
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("OpenCompose"))) { _ in
            selectedTab = 0
            selectedWritingMode = .dailyHabit
            showNewWritingView = true
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("OpenEntry"))) { notification in
            guard let userInfo = notification.userInfo,
                  let idString = userInfo["entryId"] as? String,
                  let uuid = UUID(uuidString: idString) else { return }
            if let entry = viewModel.entries.first(where: { $0.id == uuid }) {
                deepLinkEntry = entry
            }
        }
        // Present deep-linked entry
        .sheet(item: $deepLinkEntry) { entry in
            NavigationView {
                EntryDetailView(entry: entry, viewModel: viewModel)
                    .environmentObject(themeManager)
            }
        }
    }
}

// Custom view modifier to apply .tabBarMinimizeBehavior(.onScrollDown) on iOS 26+
struct TabBarMinimizeBehaviorModifier: ViewModifier {
    func body(content: Content) -> some View {
        // Temporarily removed iOS 26 availability check for development
        //content.tabBarMinimizeBehavior(.onScrollDown) // iOS 26+ only: Uncomment when iOS 26 is available
        content // fallback for pre-iOS 26
    }
}

// Custom view modifier to apply .glassEffect(.regular.interactive()) on iOS 26+
struct GlassEffectModifier: ViewModifier {
    func body(content: Content) -> some View {
        // Temporarily removed iOS 26 availability check for development
        //content.glassEffect(.regular.interactive()) // iOS 26+ only: Uncomment when iOS 26 is available
        content // fallback for pre-iOS 26
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
#endif
