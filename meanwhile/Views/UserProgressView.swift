import SwiftUI

// Define the segments
enum ProgressSegment: String, CaseIterable, Identifiable {
    case habits = "Habits"
    case insights = "Insights"
    case milestones = "Milestones"
    
    var id: String { self.rawValue }
}

// Define the timeframe filter
enum TimeframeFilter: String, CaseIterable {
    case week = "Week"
    case month = "Month"
    case year = "Year"
    case total = "Total"
}

// Rename the struct
struct UserProgressView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @State private var selectedSegment: ProgressSegment = .habits // State for picker
    
    // Keep state related to the original Habits view if needed by its subviews
    @State private var selectedDate = Date()
    @State private var isSyncing = false
    @State private var syncTimer: Timer?
    @State private var cachedStreak: Int = 0
    @State private var cachedLifetimeDays: Int = 0
    @State private var cachedLongestStreak: Int = 0
    @State private var cachedWrittenDates: [Date] = []
    @State private var lastUpdateTime = Date()
    private let updateInterval: TimeInterval = 60 // Update every minute
    private let calendar = Calendar.current
    @State private var selectedTimeframe = TimeframeFilter.week
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Title
            Text("Progress") // Changed title
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(themeManager.currentTheme.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.top)
                .background(themeManager.currentTheme.background)
            
            // Segmented Picker
            Picker("Select View", selection: $selectedSegment) {
                ForEach(ProgressSegment.allCases) { segment in
                    Text(segment.rawValue).tag(segment)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(themeManager.currentTheme.background) // Match background

            // Content based on picker selection
            Group {
                switch selectedSegment {
                case .habits:
                    HabitsContentView( // Extracted original Habits content
                        selectedDate: $selectedDate,
                        cachedStreak: $cachedStreak,
                        cachedLifetimeDays: $cachedLifetimeDays,
                        cachedLongestStreak: $cachedLongestStreak,
                        cachedWrittenDates: $cachedWrittenDates
                    )
                case .insights:
                    WritingInsightsView() // Embed Insights view
                        .padding(.top, 8) // Add some top padding if needed
                case .milestones:
                    MilestonesView() // Embed Milestones view
                        .padding(.top, 8) // Add some top padding if needed
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity) // Allow content to expand
        }
        .background(themeManager.currentTheme.background.ignoresSafeArea()) // Extend background
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { // Keep toolbar if needed, maybe adjust items
            ToolbarItem(placement: .navigationBarTrailing) {
                if isSyncing {
                    SwiftUI.ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                } else {
                    Button(action: {
                        Task {
                            // Sync data relevant to the *currently visible* segment if needed
                            // Or just sync all habit data regardless
                            await syncHabitData(forceRefresh: true)
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(themeManager.currentTheme.accent)
                    }
                }
            }
        }
        .onAppear {
            Task {
                await syncHabitData(forceRefresh: true) // Sync data needed for Habits tab
                setupTimer()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("HabitsDataReset"))) { _ in
            Task {
                await syncHabitData(forceRefresh: true)
            }
        }
        .onDisappear {
            syncTimer?.invalidate()
            syncTimer = nil
        }
    }
    
    // Renamed original syncData function
    private func syncHabitData(forceRefresh: Bool) async {
        let now = Date()
        guard forceRefresh || now.timeIntervalSince(lastUpdateTime) >= updateInterval else { return }
        
        isSyncing = true
        defer { isSyncing = false }
        
        // Try to force sync first if we're doing a manual refresh
        if forceRefresh {
            do {
                try await HabitsManager.forceFullSync()
            } catch {
                print("Force sync failed: \(error.localizedDescription)")
            }
        }
        
        // Update UI with current values from HabitsManager
        let habitsManager = HabitsManager.shared
        cachedStreak = habitsManager.currentStreak
        cachedLifetimeDays = habitsManager.lifetimeWritingDays
        cachedLongestStreak = habitsManager.longestStreak
        cachedWrittenDates = habitsManager.writtenDates
        
        print("📊 ProgressView Habits updated with: Streak=\(cachedStreak), Lifetime=\(cachedLifetimeDays), Longest=\(cachedLongestStreak), Dates=\(cachedWrittenDates.count)")
        
        lastUpdateTime = now
    }

    // Keep helper functions needed by HabitsContentView
    private func setupTimer() {
        syncTimer?.invalidate()
        syncTimer = Timer.scheduledTimer(withTimeInterval: updateInterval, repeats: true) { _ in
            Task {
                await syncHabitData(forceRefresh: false)
            }
        }
    }
}

// MARK: - Extracted Habits Content View
struct HabitsContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var selectedDate: Date
    @Binding var cachedStreak: Int
    @Binding var cachedLifetimeDays: Int
    @Binding var cachedLongestStreak: Int
    @Binding var cachedWrittenDates: [Date]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Stats Cards
                VStack(spacing: 12) {
                    HStack(spacing: 15) {
                        StreakCard(
                            title: "Current Streak",
                            value: cachedStreak,
                            subtitle: "days in a row",
                            icon: "flame.fill",
                            iconColor: .orange,
                            backgroundColor: themeManager.currentTheme.elementBackground
                        )
                        
                        StreakCard(
                            title: "Lifetime Count",
                            value: cachedLifetimeDays,
                            subtitle: "total days",
                            icon: "calendar.badge.checkmark",
                            iconColor: themeManager.currentTheme.accent,
                            backgroundColor: themeManager.currentTheme.elementBackground
                        )
                    }
                    .padding(.horizontal)
                    
                    // Personal Best Card
                    PersonalBestCard(
                        value: cachedLongestStreak,
                        backgroundColor: themeManager.currentTheme.elementBackground
                    )
                    .padding(.horizontal)
                }
                
                // Month Navigator and Calendar
                MonthNavigatorView(selectedDate: $selectedDate)
                    .padding(.horizontal)
                
                CalendarGridView(
                    selectedDate: $selectedDate,
                    writtenDates: cachedWrittenDates
                )
                .padding(.horizontal)
            }
            .padding(.top, 8)
            .padding(.bottom, 30) // Adjusted padding
        }
    }
}


// MARK: - Supporting Views (StreakCard, PersonalBestCard, CalendarGridView, MonthNavigatorView)
// These remain largely unchanged from the original HabitsView file

struct StreakCard: View {
    @EnvironmentObject var themeManager: ThemeManager // Add EnvironmentObject
    let title: String
    let value: Int
    let subtitle: String
    let icon: String
    let iconColor: Color
    let backgroundColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(themeManager.currentTheme.subtitle) // Use theme
            }
            
            Text("\(value)")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(themeManager.currentTheme.text) // Use theme
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(themeManager.currentTheme.subtitle) // Use theme
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(backgroundColor) // Keep passed background color
        .cornerRadius(12)
    }
}

struct PersonalBestCard: View {
    @EnvironmentObject var themeManager: ThemeManager // Add EnvironmentObject
    let value: Int
    let backgroundColor: Color
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("Personal Best")
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.subtitle) // Use theme
                
                Text("\(value) day streak")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.currentTheme.text) // Use theme
            }
            
            Spacer()
            
            Image(systemName: "trophy.fill")
                .font(.system(size: 40))
                .foregroundColor(.yellow) // Keep trophy yellow
        }
        .padding()
        .background(backgroundColor) // Keep passed background color
        .cornerRadius(12)
    }
}

struct CalendarGridView: View {
    @EnvironmentObject var themeManager: ThemeManager // Add EnvironmentObject
    @Binding var selectedDate: Date
    let writtenDates: [Date]
    private let calendar = Calendar.current
    private let daysOfWeek = ["S", "M", "T", "W", "T", "F", "S"]
    
    var body: some View {
        VStack {
            // Days of the week header
            HStack {
                // Iterate over indices to provide unique IDs
                ForEach(0..<daysOfWeek.count, id: \.self) { index in
                    Text(daysOfWeek[index])
                        .frame(maxWidth: .infinity)
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle) // Use theme
                }
            }
            
            // Calendar grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) {
                ForEach(fetchDates(), id: \.self) { date in
                    ZStack {
                        Circle()
                            .fill(dateBackgroundColor(date))
                            .frame(width: 35, height: 35)
                            .opacity(isDateWritten(date) ? 1 : 0) // Show background only if written

                        Circle()
                            .stroke(dateBorderColor(date), lineWidth: isDateToday(date) ? 2 : 0) // Border for today
                            .frame(width: 35, height: 35)

                        Text("\(dayOfMonth(date))")
                            .foregroundColor(dateTextColor(date))
                            .font(.system(size: 14))
                    }
                    .opacity(isDateInCurrentMonth(date) ? 1 : 0.3) // Dim dates outside current month
                }
            }
        }
    }
    
    // Helper functions remain the same...
    private func fetchDates() -> [Date] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: selectedDate),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start),
              let monthLastWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.end - 1) // Adjust for last day
        else { return [] }

        let start = monthFirstWeek.start
        let end = monthLastWeek.end
        
        var dates: [Date] = []
        var currentDate = start
        while currentDate < end {
            dates.append(currentDate)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        return dates
    }

    private func dayOfMonth(_ date: Date) -> Int {
        calendar.component(.day, from: date)
    }

    private func isDateInCurrentMonth(_ date: Date) -> Bool {
        calendar.isDate(date, equalTo: selectedDate, toGranularity: .month)
    }

    private func isDateWritten(_ date: Date) -> Bool {
        writtenDates.contains { calendar.isDate($0, inSameDayAs: date) }
    }

    private func isDateToday(_ date: Date) -> Bool {
        calendar.isDateInToday(date)
    }

    private func dateBackgroundColor(_ date: Date) -> Color {
        isDateWritten(date) ? themeManager.currentTheme.accent : Color.clear
    }

    private func dateBorderColor(_ date: Date) -> Color {
        isDateToday(date) ? themeManager.currentTheme.text : Color.clear
    }

    private func dateTextColor(_ date: Date) -> Color {
        if isDateWritten(date) {
            return .white // High contrast for written days
        } else if isDateToday(date) {
            return themeManager.currentTheme.text // Today's date
        } else {
            return themeManager.currentTheme.subtitle // Default date color
        }
    }
}


struct MonthNavigatorView: View {
    @EnvironmentObject var themeManager: ThemeManager // Add EnvironmentObject
    @Binding var selectedDate: Date
    private let calendar = Calendar.current
    
    var body: some View {
        HStack {
            Button(action: { previousMonth() }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(themeManager.currentTheme.accent) // Use theme
            }
            
            Spacer()
            
            Text(monthYearString())
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text) // Use theme
            
            Spacer()
            
            Button(action: { nextMonth() }) {
                Image(systemName: "chevron.right")
                    .foregroundColor(themeManager.currentTheme.accent) // Use theme
            }
        }
        .padding(.vertical, 8)
    }
    
    private func monthYearString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedDate)
    }
    
    private func nextMonth() {
        if let newDate = calendar.date(byAdding: .month, value: 1, to: selectedDate) {
            selectedDate = newDate
        }
    }
    
    private func previousMonth() {
        if let newDate = calendar.date(byAdding: .month, value: -1, to: selectedDate) {
            selectedDate = newDate
        }
    }
}

#Preview {
    NavigationStack {
        UserProgressView()
            .environmentObject(ThemeManager.shared)
            .environmentObject(WritingViewModel())
    }
} 