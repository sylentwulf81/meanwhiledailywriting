import SwiftUI

struct HabitsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    @State private var selectedDate = Date()
    @State private var isSyncing = false
    @State private var syncTimer: Timer?
    
    // Cache values to reduce redraws
    @State private var cachedStreak: Int = 0
    @State private var cachedLifetimeDays: Int = 0
    @State private var cachedLongestStreak: Int = 0
    @State private var cachedWrittenDates: [Date] = []
    @State private var lastUpdateTime = Date()
    private let updateInterval: TimeInterval = 60 // Update every minute
    
    // For monthly view
    private let calendar = Calendar.current
    private var currentMonth: Int {
        calendar.component(.month, from: selectedDate)
    }
    private var currentYear: Int {
        calendar.component(.year, from: selectedDate)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Title in same position/style as EntriesTab
            Text("Writing Habits")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(themeManager.currentTheme.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.top)
                .background(themeManager.currentTheme.background)
            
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
                .padding(.bottom, 100)
            }
        }
        .background(themeManager.currentTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if isSyncing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                } else {
                    Button(action: {
                        Task {
                            await syncData(forceRefresh: true)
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
                await syncData(forceRefresh: true)
                setupTimer()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("HabitsDataReset"))) { _ in
            Task {
                await syncData(forceRefresh: true)
            }
        }
        .onDisappear {
            syncTimer?.invalidate()
            syncTimer = nil
        }
    }
    
    private func setupTimer() {
        // Cancel existing timer
        syncTimer?.invalidate()
        
        // Create new timer
        syncTimer = Timer.scheduledTimer(withTimeInterval: updateInterval, repeats: true) { _ in
            Task {
                await syncData(forceRefresh: false)
            }
        }
    }
    
    private func syncData(forceRefresh: Bool) async {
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
                // Continue anyway to get what data we can
            }
        }
        
        // Update UI with current values
        let habitsManager = HabitsManager.shared
        // These properties are not async, so no need for await
        cachedStreak = habitsManager.currentStreak
        cachedLifetimeDays = habitsManager.lifetimeWritingDays
        cachedLongestStreak = habitsManager.longestStreak
        cachedWrittenDates = habitsManager.writtenDates
        
        print("📊 HabitsView updated with: Streak=\(cachedStreak), Lifetime=\(cachedLifetimeDays), Longest=\(cachedLongestStreak), Dates=\(cachedWrittenDates.count)")
        
        lastUpdateTime = now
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

// MARK: - Supporting Views

struct StreakCard: View {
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
                    .foregroundColor(.secondary)
            }
            
            Text("\(value)")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(.primary)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(backgroundColor)
        .cornerRadius(12)
    }
}

struct PersonalBestCard: View {
    let value: Int
    let backgroundColor: Color
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("Personal Best")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Text("\(value) day streak")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }
            
            Spacer()
            
            Image(systemName: "trophy.fill")
                .font(.system(size: 40))
                .foregroundColor(.yellow)
        }
        .padding()
        .background(backgroundColor)
        .cornerRadius(12)
    }
}

struct CalendarGridView: View {
    @Binding var selectedDate: Date
    let writtenDates: [Date]
    
    private let calendar = Calendar.current
    private let daysOfWeek = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private let daysOfWeekShort = ["S", "M", "T", "W", "T", "F", "S"]
    
    private var firstDayOfMonth: Date {
        var components = DateComponents()
        components.year = calendar.component(.year, from: selectedDate)
        components.month = calendar.component(.month, from: selectedDate)
        components.day = 1
        return calendar.date(from: components) ?? Date()
    }
    
    private var lastDayOfMonth: Date {
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: firstDayOfMonth) ?? Date()
        let lastDay = calendar.date(byAdding: .day, value: -1, to: nextMonth) ?? Date()
        return lastDay
    }
    
    private var startingWeekday: Int {
        let weekday = calendar.component(.weekday, from: firstDayOfMonth)
        return weekday - 1
    }
    
    private var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: firstDayOfMonth)?.count ?? 0
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach(0..<7, id: \.self) { index in
                    Text(daysOfWeekShort[index])
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(0..<startingWeekday, id: \.self) { index in
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .id("empty-\(index)")
                }
                
                ForEach(1...daysInMonth, id: \.self) { day in
                    let date = getDate(day: day)
                    let hasWritten = hasWrittenOn(date: date)
                    let isToday = isDateToday(date)
                    let dayId = "\(calendar.component(.year, from: selectedDate))-\(calendar.component(.month, from: selectedDate))-\(day)"
                    
                    ZStack {
                        Circle()
                            .fill(hasWritten ? .accentColor : Color.clear)
                            .aspectRatio(1, contentMode: .fit)
                        
                        if isToday && !hasWritten {
                            Circle()
                                .strokeBorder(.secondary, lineWidth: 1)
                        }
                        
                        Text("\(day)")
                            .font(.caption)
                            .fontWeight(hasWritten || isToday ? .bold : .regular)
                            .foregroundColor(hasWritten ? .white : .primary)
                    }
                    .aspectRatio(1, contentMode: .fit)
                    .id(dayId)
                }
            }
        }
        .padding()
        .background(.background)
        .cornerRadius(12)
    }
    
    private func getDate(day: Int) -> Date {
        var components = DateComponents()
        components.year = calendar.component(.year, from: selectedDate)
        components.month = calendar.component(.month, from: selectedDate)
        components.day = day
        return calendar.date(from: components) ?? Date()
    }
    
    private func hasWrittenOn(date: Date) -> Bool {
        writtenDates.contains {
            calendar.isDate($0, inSameDayAs: date)
        }
    }
    
    private func isDateToday(_ date: Date) -> Bool {
        calendar.isDateInToday(date)
    }
}

struct MonthNavigatorView: View {
    @Binding var selectedDate: Date
    
    var body: some View {
        HStack {
            Button(action: { previousMonth() }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.accentColor)
            }
            
            Spacer()
            
            Text(monthYearString())
                .font(.headline)
                .foregroundColor(.primary)
            
            Spacer()
            
            Button(action: { nextMonth() }) {
                Image(systemName: "chevron.right")
                    .foregroundColor(.accentColor)
            }
        }
        .padding(.horizontal)
    }
    
    private func monthYearString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedDate)
    }
    
    private func nextMonth() {
        if let newDate = Calendar.current.date(byAdding: .month, value: 1, to: selectedDate) {
            selectedDate = newDate
        }
    }
    
    private func previousMonth() {
        if let newDate = Calendar.current.date(byAdding: .month, value: -1, to: selectedDate) {
            selectedDate = newDate
        }
    }
}

#Preview {
    NavigationView {
        HabitsView(viewModel: WritingViewModel())
            .environmentObject(ThemeManager.shared)
    }
} 