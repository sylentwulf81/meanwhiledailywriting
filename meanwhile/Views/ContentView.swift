import SwiftUI

struct ContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var languageManager: LanguageManager
    @StateObject private var viewModel = WritingViewModel()
    
    // MARK: - State Properties
    @State private var showingWritingView = false
    @State private var showingAlreadyWrittenAlert = false
    @State private var selectedTab = 0
    @State private var isViewingEntry = false
    @State private var searchText = ""
    @State private var selectedFilter: EntryFilter = .all
    @State private var isSyncing = false
    @State private var showingCloudError = false
    @State private var cloudErrorMessage = ""
    @State private var isLoading = true
    @State private var syncTask: Task<Void, Never>?
    
    private let isIPad = UIDevice.current.userInterfaceIdiom == .pad
    private let syncTimer = Timer.publish(every: 900, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if isIPad {
                iPadLayout()
            } else {
                iPhoneLayout()
            }
        }
        .onAppear {
            updateAppearanceWithTheme()
            syncTask?.cancel()
            syncTask = Task {
                await performSync()
            }
        }
        .onChange(of: themeManager.currentTheme.id) { _, _ in
            updateAppearanceWithTheme()
        }
        .onReceive(syncTimer) { _ in
            Task {
                try? await Task.sleep(nanoseconds: 100_000_000)
                await performSync()
            }
        }
        .onDisappear {
            syncTask?.cancel()
            syncTask = nil
        }
        .sheet(isPresented: $showingWritingView) {
            WritingView(viewModel: viewModel)
        }
        .withAlerts(
            showingAlreadyWrittenAlert: $showingAlreadyWrittenAlert,
            showingCloudError: $showingCloudError,
            cloudErrorMessage: cloudErrorMessage,
            remainingTimeMessage: remainingTimeMessage
        )
    }
}

// MARK: - Layout Components
private extension ContentView {
    func iPhoneLayout() -> some View {
        ZStack(alignment: .bottom) {
            themeManager.currentTheme.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                tabContent
                    .safeAreaInset(edge: .bottom) {
                        Color.clear.frame(height: 49)
                    }
            }
            
            TabBar(selectedTab: $selectedTab)
                .background(themeManager.currentTheme.background)
            
            if selectedTab == 0 && !isViewingEntry {
                floatingWriteButton
            }
        }
    }
    
    func iPadLayout() -> some View {
        HStack(spacing: 0) {
            ipadSidebar
            tabContent
            
            if selectedTab == 0 && !isViewingEntry {
                iPadWriteButton
            }
        }
    }
    
    var floatingWriteButton: some View {
        Button(action: {
            if viewModel.hasWrittenToday {
                showingAlreadyWrittenAlert = true
            } else {
                showingWritingView = true
            }
        }) {
            ZStack {
                Circle()
                    .fill(themeManager.currentTheme.button)
                    .frame(width: 70, height: 70)
                    .shadow(color: Color.black.opacity(0.25), radius: 6, x: 0, y: 3)
                
                Image(systemName: "pencil.line")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(themeManager.currentTheme.buttonelement)
            }
        }
        .offset(y: -30)
        .zIndex(1)
    }
    
    var iPadWriteButton: some View {
        Button(action: {
            if viewModel.hasWrittenToday {
                showingAlreadyWrittenAlert = true
            } else {
                showingWritingView = true
            }
        }) {
            ZStack {
                Circle()
                    .fill(themeManager.currentTheme.button)
                    .frame(width: 70, height: 70)
                    .shadow(color: Color.black.opacity(0.25), radius: 6, x: 0, y: 3)
                
                Image(systemName: "pencil.line")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(themeManager.currentTheme.buttonelement)
            }
        }
        .padding(.trailing, 0)
        .padding(.bottom, 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .animation(.easeInOut, value: selectedTab)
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
                    .foregroundColor(selectedTab == index ? themeManager.currentTheme.accent : themeManager.currentTheme.subtitle)
                }
            }
        }
        .padding(.top, 0)
        .frame(width: 80)
        .background(themeManager.currentTheme.callout)
    }
}

// MARK: - Tab Content
private extension ContentView {
    var tabContent: some View {
        Group {
            switch selectedTab {
            case 0:
                EntriesTab(
                    viewModel: viewModel,
                    searchText: $searchText,
                    selectedFilter: $selectedFilter,
                    isLoading: $isLoading,
                    isViewingEntry: $isViewingEntry
                )
            case 1:
                NavigationStack {
                    FavoritesView(viewModel: viewModel)
                }
            case 2:
                NavigationStack {
                    HabitsView(viewModel: viewModel)
                }
            case 3:
                GuidesView()
            case 4:
                NavigationStack {
                    SettingsView(viewModel: viewModel)
                }
            default:
                EmptyView()
            }
        }
        .background(themeManager.currentTheme.background)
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
            .alert("Already Written".localized, isPresented: showingAlreadyWrittenAlert) {
                Button("OK".localized, role: .cancel) {}
            } message: {
                Text(remainingTimeMessage())
            }
            .alert("iCloud Sync Error".localized, isPresented: showingCloudError) {
                Button("OK".localized, role: .cancel) {}
            } message: {
                Text(cloudErrorMessage)
            }
    }
}

// MARK: - Helper Functions
private extension ContentView {
    func getIconForTab(_ tab: Int) -> String {
        switch tab {
        case 0: return "book.pages"
        case 1: return "pin.circle"
        case 2: return "flame.fill"
        case 3: return "book.fill"
        case 4: return "gearshape.fill"
        default: return "questionmark"
        }
    }
    
    func getTitleForTab(_ tab: Int) -> String {
        switch tab {
        case 0: return "Entries"
        case 1: return "Collection"
        case 2: return "Habits"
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
            return "You've already written your entry for today.\n\nI'll see you again in \(totalMinutes) minutes.".localized
        } else {
            return "You've already written your entry for today.\n\nI'll see you again in \(time.hours) hours.".localized
        }
    }
    
    func updateAppearanceWithTheme() {
        UINavigationBar.appearance().largeTitleTextAttributes = [
            .foregroundColor: UIColor(themeManager.currentTheme.title)
        ]
        UINavigationBar.appearance().titleTextAttributes = [
            .foregroundColor: UIColor(themeManager.currentTheme.title)
        ]
    }
    
    func performSync() async {
        if isSyncing { return }
        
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
        .environmentObject(LanguageManager.shared)
}

