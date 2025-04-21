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
    @State private var showingWritingSheet = false
    
    private let isIPad = UIDevice.current.userInterfaceIdiom == .pad
    private let syncTimer = Timer.publish(every: 900, on: .main, in: .common).autoconnect()

    init() {
        // Configure tab bar appearance
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithTransparentBackground()
        tabBarAppearance.stackedLayoutAppearance.normal.titlePositionAdjustment = UIOffset(horizontal: 0, vertical: -3)
        tabBarAppearance.stackedLayoutAppearance.selected.titlePositionAdjustment = UIOffset(horizontal: 0, vertical: -3)
        
        // Adjust icon size
        tabBarAppearance.stackedLayoutAppearance.normal.iconColor = .gray
        tabBarAppearance.stackedLayoutAppearance.selected.iconColor = .systemBlue
        
        // Make tab bar more compact
        if let font = UIFont.systemFont(ofSize: 10) as? UIFont {
            tabBarAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [.font: font]
            tabBarAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [.font: font]
        }
        
        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        UITabBar.appearance().itemSpacing = 2
        UITabBar.appearance().itemWidth = 52
    }

    var body: some View {
        Group {
            if isIPad {
                iPadLayout()
                    .environmentObject(navigationManager)
                    .sheet(isPresented: $showingWritingSheet) {
                        NavigationView {
                            WritingView()
                        }
                    }
            } else {
                iPhoneLayout()
                    .environmentObject(navigationManager)
                    .sheet(isPresented: $showingWritingSheet) {
                        NavigationView {
                            WritingView()
                        }
                    }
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
                
                // 3. Custom tab bar background
                Rectangle()
                    .fill(themeManager.effectiveTheme.background)
                    .frame(height: 49) // Standard tab bar height
                    .overlay(TabBar(selectedTab: $selectedTab))
            }
            
            // 4. Floating button
            if selectedTab == 0 && (navigationManager.paths[0]?.isEmpty ?? true) && !isViewingEntry {
                floatingWriteButton
                    .offset(x: 100, y: -70)
                    .zIndex(1)
            }
        }
        .ignoresSafeArea(.keyboard)
    }
    
    func iPadLayout() -> some View {
        ZStack(alignment: .bottom) {
            // Full screen background
            themeManager.effectiveTheme.background
                .ignoresSafeArea()
            
            // Main content with full width
            VStack(spacing: 0) {
                tabContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Bottom tab bar
                HStack(spacing: 0) {
                    ForEach(0..<5) { index in
                        Button(action: {
                            selectedTab = index
                        }) {
                            VStack(spacing: 6) {
                                Image(systemName: getIconForTab(index))
                                    .font(.system(size: 22))
                                
                                Text(getTitleForTab(index))
                                    .font(.caption)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .foregroundColor(selectedTab == index ? themeManager.effectiveTheme.accent : themeManager.effectiveTheme.subtitle)
                        }
                    }
                }
                .background(
                    Rectangle()
                        .fill(themeManager.effectiveTheme.background)
                        .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: -1)
                )
                .frame(height: 60)
            }
            
            // Floating write button
            if selectedTab == 0 && (navigationManager.paths[0]?.isEmpty ?? true) && !isViewingEntry {
                iPadWriteButton
                    .padding([.trailing, .bottom], 20)
                    .offset(y: -70)
            }
        }
    }
    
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
    
    private func handleWriteButtonTap() {
        navigateToWritingView()
    }
    
    private func navigateToWritingView() {
        // Check for entry limit (once per day in Daily Habit)
        if viewModel.hasWrittenToday {
            showingAlreadyWrittenAlert = true
        } else {
            // Use a sheet instead of navigation path
            showingWritingSheet = true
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
                    .navigationDestination(for: WritingDestination.self) { _ in
                        WritingView()
                    }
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

