import SwiftUI

struct ContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    // Navigation Manager for popping tabs to root
    @StateObject private var navigationManager = NavigationManager()
    
    // MARK: - State Properties
    @State private var showingWritingView = false
    @State private var showingAlreadyWrittenAlert = false
    @State private var selectedTab = 0
    @State private var isViewingEntry = false
    @State private var searchText = ""
    @State private var previousTab: Int? // Track previous tab for pop-to-root
    @State private var selectedFilter: EntryFilter = .all
    @State private var isSyncing = false
    @State private var showingCloudError = false
    @State private var cloudErrorMessage = ""
    @State private var isLoading = false
    @State private var syncTask: Task<Void, Never>?
    @State private var lastThemeUpdate = Date()
    
    private let isIPad = UIDevice.current.userInterfaceIdiom == .pad
    private let syncTimer = Timer.publish(every: 900, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if isIPad {
                iPadLayout()
                    .environmentObject(navigationManager)
            } else {
                iPhoneLayout()
                    .environmentObject(navigationManager)
            }
        }
        .onAppear {
            updateAppearanceWithTheme()
            setupTabBarThemeObservers()
            
            // Only start a sync if it's been more than 5 seconds since last theme change
            // This prevents unnecessary syncs when just changing themes
            if Date().timeIntervalSince(lastThemeUpdate) > 5 {
                syncTask?.cancel()
                syncTask = Task {
                    await performSync()
                    // Ensure loading state is set to false regardless of sync outcome
                    if isLoading {
                        await MainActor.run {
                            isLoading = false
                        }
                    }
                }
            } else {
                // Make sure we clear loading state even when skipping sync
                isLoading = false
            }
        }
        .onChange(of: themeManager.effectiveTheme.id) { _, _ in
            updateAppearanceWithTheme()
            lastThemeUpdate = Date() // Track when theme was last changed
        }
        .onReceive(syncTimer) { _ in
            Task {
                // Only perform sync if it's been more than 5 seconds since last theme change
                if Date().timeIntervalSince(lastThemeUpdate) > 5 {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    await performSync()
                    // Ensure loading state is set to false regardless of sync outcome
                    if isLoading {
                        await MainActor.run {
                            isLoading = false
                        }
                    }
                }
            }
        }
        .onDisappear {
            syncTask?.cancel()
            syncTask = nil
        }
        .withAlerts(
            showingAlreadyWrittenAlert: $showingAlreadyWrittenAlert,
            showingCloudError: $showingCloudError,
            cloudErrorMessage: cloudErrorMessage,
            remainingTimeMessage: remainingTimeMessage
        )
        // Add onChange to handle tapping the active tab
        .onChange(of: selectedTab) { oldValue, newValue in
            if oldValue == newValue {
                // Tapped the same tab again, pop to root
                navigationManager.popToRoot(for: newValue)
            }
            // Update previous tab tracker
            previousTab = oldValue
        }
    }
    
    // Helper function to create a Binding<NavigationPath> for a given tab index
    private func pathBinding(for index: Int) -> Binding<NavigationPath> {
        Binding(
            // Safely get the path, return empty if somehow nil (shouldn't happen with current init)
            get: { navigationManager.paths[index] ?? NavigationPath() },
            // Set the path back into the dictionary
            set: { navigationManager.paths[index] = $0 }
        )
    }
    
    // MARK: - Theme Methods
    private func updateAppearanceWithTheme() {
        UINavigationBar.appearance().largeTitleTextAttributes = [
            .foregroundColor: UIColor(themeManager.effectiveTheme.title)
        ]
        UINavigationBar.appearance().titleTextAttributes = [
            .foregroundColor: UIColor(themeManager.effectiveTheme.title)
        ]
    }
    
    private func setupTabBarThemeObservers() {
        // Find the active window scene and its windows
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return
        }
        
        findAndUpdateTabBarControllers(in: window.rootViewController)
    }
    
    private func findAndUpdateTabBarControllers(in viewController: UIViewController?) {
        guard let viewController = viewController else { return }
        
        // If it's a tab bar controller, enable theme updates
        if viewController is UITabBarController {
            // Remove the call to the non-existent method
            // tabBarController.enableThemeUpdates()
        }
        
        // Check for presented view controllers
        if let presented = viewController.presentedViewController {
            findAndUpdateTabBarControllers(in: presented)
        }
        
        // Check for child view controllers
        for child in viewController.children {
            findAndUpdateTabBarControllers(in: child)
        }
        
        // Check for navigation controller
        if let navController = viewController as? UINavigationController {
            for child in navController.viewControllers {
                findAndUpdateTabBarControllers(in: child)
            }
        }
    }
}

// MARK: - Layout Components
private extension ContentView {
    func iPhoneLayout() -> some View {
        ZStack(alignment: .bottom) {
            // 1. Full background
            themeManager.effectiveTheme.background
                .ignoresSafeArea()
            
            // 2. Main content
            VStack(spacing: 0) {
                tabContent
                
                // 3. Tab bar
                TabBar(selectedTab: $selectedTab)
            }
            
            // 4. Floating button
            // Show only on tab 0 AND when navigation path for tab 0 is empty
            if selectedTab == 0 && (navigationManager.paths[0]?.isEmpty ?? true) && !isViewingEntry {
                floatingWriteButton
                    .offset(x: 100, y: -70)
                    .zIndex(1)
            }
        }
        .ignoresSafeArea(.keyboard)
    }
    
    func iPadLayout() -> some View {
        HStack(spacing: 0) {
            ipadSidebar
            
            ZStack(alignment: .bottomTrailing) {
                tabContent
                
                // Show only on tab 0 AND when navigation path for tab 0 is empty
                if selectedTab == 0 && (navigationManager.paths[0]?.isEmpty ?? true) && !isViewingEntry {
                    iPadWriteButton
                        .padding(.trailing, 0)
                        .padding(.bottom, 0)
                }
            }
            .background(themeManager.effectiveTheme.background.ignoresSafeArea())
        }
    }
    
    var ipadSidebar: some View {
        VStack(spacing: 30) {
            ForEach(0..<5) { index in
                Button(action: {
                    selectedTab = index
                }) {
                    VStack(spacing: 8) {
                        Image(systemName: getIconForTab(index))
                            .font(.system(size: 24))
                        
                        Text(getTitleForTab(index))
                            .font(.caption2)
                    }
                    .foregroundColor(selectedTab == index ? themeManager.effectiveTheme.accent : themeManager.effectiveTheme.subtitle)
                }
            }
        }
        .padding(.vertical, 30)
        .frame(minWidth: 80, maxWidth: 100)
        .background(themeManager.effectiveTheme.background.ignoresSafeArea())
    }
    
    // Restore floatingWriteButton computed property
    var floatingWriteButton: some View {
        Button(action: handleWriteButtonTap) { // Use shared action
            ZStack {
                Circle()
                    .fill(themeManager.effectiveTheme.button)
                    .frame(width: 75, height: 75)
                    .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 2)
                
                Image(systemName: "pencil.line")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(themeManager.effectiveTheme.buttonelement)
            }
        }
        .zIndex(1)
    }
    
    // Restore iPadWriteButton computed property
    var iPadWriteButton: some View {
        Button(action: handleWriteButtonTap) { // Use shared action
            ZStack {
                Circle()
                    .fill(themeManager.effectiveTheme.button)
                    .frame(width: 60, height: 60)
                    .shadow(color: Color.black.opacity(0.25), radius: 4, x: 0, y: 2)
                
                Image(systemName: "pencil.line")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundColor(themeManager.effectiveTheme.buttonelement)
            }
        }
        .animation(.easeInOut(duration: 0.1), value: selectedTab)
    }
    
    // Shared action for both buttons
    private func handleWriteButtonTap() {
        if viewModel.hasWrittenToday {
            showingAlreadyWrittenAlert = true
        } else {
            // Programmatically navigate by appending to the path of the first tab (index 0)
            // Ensure path exists for the tab
            if navigationManager.paths[0] != nil {
                navigationManager.paths[0]?.append(WritingDestination()) // Append destination marker
            } else {
                print("Error: Navigation path for tab 0 not found.")
                // Fallback or error handling needed?
            }
            // showingWritingView = true // Old sheet logic removed
        }
    }
}

// MARK: - Tab Content
private extension ContentView {
    var tabContent: some View {
        Group {
            switch selectedTab {
            case 0:
                NavigationStack(path: pathBinding(for: 0)) {
                    EntriesTab(
                        searchText: $searchText,
                        selectedFilter: $selectedFilter,
                        isLoading: $isLoading,
                        isViewingEntry: $isViewingEntry
                    )
                }
            case 1:
                NavigationStack(path: pathBinding(for: 1)) {
                    FavoritesView()
                }
            case 2:
                NavigationStack(path: pathBinding(for: 2)) {
                    UserProgressView()
                }
            case 3:
                NavigationStack(path: pathBinding(for: 3)) {
                    GuidesView()
                }
            case 4:
                NavigationStack(path: pathBinding(for: 4)) {
                    SettingsView()
                }
            default:
                EmptyView()
            }
        }
        .background(themeManager.effectiveTheme.background)
    }
}

// MARK: - Alerts
private extension View {
    func withAlerts(
        showingAlreadyWrittenAlert: Binding<Bool>,
        showingCloudError: Binding<Bool>,
        cloudErrorMessage: String,
        remainingTimeMessage: @escaping () -> String
    ) -> some View {
        self
            .alert("Already Written", isPresented: showingAlreadyWrittenAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(remainingTimeMessage())
            }
            .alert("iCloud Sync Error", isPresented: showingCloudError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(cloudErrorMessage)
            }
    }
}

// MARK: - Helper Functions
private extension ContentView {
    func getIconForTab(_ index: Int) -> String {
        switch index {
        case 0: return "book.closed"
        case 1: return "heart"
        case 2: return "chart.bar.xaxis"
        case 3: return "lightbulb"
        case 4: return "gear"
        default: return "questionmark"
        }
    }
    
    func getTitleForTab(_ index: Int) -> String {
        switch index {
        case 0: return "Journal"
        case 1: return "Favorites"
        case 2: return "Progress"
        case 3: return "Guides"
        case 4: return "Settings"
        default: return ""
        }
    }
    
    func nextMidnight() -> Date {
        let calendar = Calendar.current
        let now = Date()
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
              let nextMidnight = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: tomorrow) else {
            return now
        }
        return nextMidnight
    }
    
    func timeUntilNextWrite() -> (hours: Int, minutes: Int) {
        let calendar = Calendar.current
        let now = Date()
        let next = nextMidnight()
        let components = calendar.dateComponents([.hour, .minute], from: now, to: next)
        return (hours: components.hour ?? 0, minutes: components.minute ?? 0)
    }
    
    func remainingTimeMessage() -> String {
        let time = timeUntilNextWrite()
        let totalMinutes = time.hours * 60 + time.minutes
        
        if totalMinutes < 60 {
            return "You've already written your entry for today.\n\nI'll see you again in \(totalMinutes) minutes."
        } else if totalMinutes == 60 {
            return "You've already written your entry for today. \n\nI'll see you again in \(time.hours) hour."
        } else {
            return "You've already written your entry for today.\n\nI'll see you again in \(time.hours) hours."
        }
    }
    
    func performSync() async {
        // Avoid syncing if we've changed themes recently
        if Date().timeIntervalSince(lastThemeUpdate) < 5 {
            print("ℹ️ Cloud sync skipped: recent theme change")
            return
        }
        
        if isSyncing { 
            print("ℹ️ Cloud sync skipped: already syncing")
            return 
        }
        
        await MainActor.run {
            isSyncing = true
            isLoading = true
        }
        
        do {
            try await viewModel.syncWithCloud()
            
            await MainActor.run {
                isSyncing = false
                isLoading = false
            }
        } catch {
            await MainActor.run {
                cloudErrorMessage = error.localizedDescription
                showingCloudError = true
                isSyncing = false
                isLoading = false
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(ThemeManager.shared)
        .environmentObject(WritingViewModel())
}

