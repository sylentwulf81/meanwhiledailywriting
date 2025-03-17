import SwiftUI

struct HabitsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: WritingViewModel
    
    @State private var selectedDate = Date()
    @State private var isSyncing = false
    
    // Timer for periodic sync
    private let syncTimer = Timer.publish(every: 300, on: .main, in: .common).autoconnect() // Sync every 5 minutes
    
    // For monthly view
    private let calendar = Calendar.current
    private var currentMonth: Int {
        calendar.component(.month, from: selectedDate)
    }
    private var currentYear: Int {
        calendar.component(.year, from: selectedDate)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Sync indicator
                if isSyncing {
                    HStack {
                        ProgressView()
                            .tint(themeManager.currentTheme.accent)
                        Text("Syncing habits...")
                            .font(.caption)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    .padding(8)
                    .background(themeManager.currentTheme.callout.opacity(0.9))
                    .cornerRadius(8)
                }
                
                // Habit Summary Cards
                HStack(spacing: 15) {
                    StreakCard(
                        title: "Current Streak",
                        value: HabitsManager.shared.currentStreak,
                        subtitle: "days in a row",
                        icon: "flame.fill",
                        iconColor: .orange,
                        backgroundColor: themeManager.currentTheme.elementBackground
                    )
                    
                    StreakCard(
                        title: "Lifetime Count",
                        value: HabitsManager.shared.lifetimeWritingDays,
                        subtitle: "total days",
                        icon: "calendar.badge.checkmark",
                        iconColor: themeManager.currentTheme.accent,
                        backgroundColor: themeManager.currentTheme.elementBackground
                    )
                }
                .padding(.horizontal)
                
                // Personal Best Card
                PersonalBestCard(
                    value: HabitsManager.shared.longestStreak,
                    backgroundColor: themeManager.currentTheme.elementBackground
                )
                .padding(.horizontal)
                
                // Month Navigator and Calendar
                VStack(spacing: 10) {
                    // Month & Year Selector
                    HStack {
                        Button(action: { previousMonth() }) {
                            Image(systemName: "chevron.left")
                                .foregroundColor(themeManager.currentTheme.accent)
                        }
                        
                        Spacer()
                        
                        Text(monthYearString())
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.text)
                        
                        Spacer()
                        
                        Button(action: { nextMonth() }) {
                            Image(systemName: "chevron.right")
                                .foregroundColor(themeManager.currentTheme.accent)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Calendar Grid
                    CalendarGridView(
                        month: currentMonth,
                        year: currentYear,
                        writtenDates: HabitsManager.shared.writtenDates,
                        accentColor: themeManager.currentTheme.accent,
                        textColor: themeManager.currentTheme.text,
                        backgroundColor: themeManager.currentTheme.elementBackground
                    )
                    .padding(.horizontal)
                }
                
                // Monthly Stats
                let monthlyStats = HabitsManager.shared.getMonthlyStats(month: currentMonth, year: currentYear)
                MonthlyStatsView(
                    stats: monthlyStats,
                    backgroundColor: themeManager.currentTheme.elementBackground,
                    accentColor: themeManager.currentTheme.accent,
                    textColor: themeManager.currentTheme.text
                )
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(themeManager.currentTheme.background.ignoresSafeArea())
        .navigationTitle("Writing Habits")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            Task {
                await syncHabits()
            }
        }
        .onReceive(syncTimer) { _ in
            Task {
                await syncHabits()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("HabitsDataReset"))) { _ in
            // Refresh the view when habits data is reset
            selectedDate = Date() // Reset to current month
        }
    }
    
    private func syncHabits() async {
        guard !isSyncing else { return }
        
        await MainActor.run {
            isSyncing = true
        }
        
        // Perform sync
        Task {
            do {
                try await HabitsManager.shared.syncWithCloud()
            } catch {
                print("Failed to sync habits: \(error.localizedDescription)")
            }
        }
        
        await MainActor.run {
            isSyncing = false
        }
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
    let month: Int
    let year: Int
    let writtenDates: [Date]
    let accentColor: Color
    let textColor: Color
    let backgroundColor: Color
    
    private let calendar = Calendar.current
    private let daysOfWeek = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private let daysOfWeekShort = ["S", "M", "T", "W", "T", "F", "S"]
    
    private var firstDayOfMonth: Date {
        var components = DateComponents()
        components.year = year
        components.month = month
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
        // Convert to 0-indexed (Sunday = 0)
        return weekday - 1
    }
    
    private var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: firstDayOfMonth)?.count ?? 0
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Days of week header - use index for unique ID
            HStack {
                ForEach(0..<7, id: \.self) { index in
                    Text(daysOfWeekShort[index])
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(textColor.opacity(0.7))
                        .frame(maxWidth: .infinity)
                }
            }
            
            // Calendar grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                // Empty spaces for start of month - create unique IDs with prefix
                ForEach(0..<startingWeekday, id: \.self) { index in
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .id("empty-\(index)")
                }
                
                // Days of the month - create unique IDs that combine month and day
                ForEach(1...daysInMonth, id: \.self) { day in
                    let date = getDate(day: day)
                    let hasWritten = hasWrittenOn(date: date)
                    let isToday = isDateToday(date)
                    let dayId = "\(year)-\(month)-\(day)" // Create unique string ID
                    
                    ZStack {
                        Circle()
                            .fill(hasWritten ? accentColor : Color.clear)
                            .aspectRatio(1, contentMode: .fit)
                        
                        if isToday && !hasWritten {
                            Circle()
                                .strokeBorder(textColor, lineWidth: 1)
                        }
                        
                        Text("\(day)")
                            .font(.caption)
                            .fontWeight(hasWritten || isToday ? .bold : .regular)
                            .foregroundColor(hasWritten ? .white : textColor)
                    }
                    .aspectRatio(1, contentMode: .fit)
                    .id(dayId) // Set the ID to be unique
                }
            }
        }
        .padding()
        .background(backgroundColor)
        .cornerRadius(12)
    }
    
    private func getDate(day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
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

struct MonthlyStatsView: View {
    let stats: MonthlyStats
    let backgroundColor: Color
    let accentColor: Color
    let textColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Monthly Progress")
                .font(.headline)
                .foregroundColor(textColor)
            
            HStack {
                VStack(alignment: .leading) {
                    Text("\(stats.daysWritten) of \(stats.daysInMonth) days")
                        .font(.subheadline)
                        .foregroundColor(textColor)
                    
                    Text("\(Int(stats.completionPercentage * 100))% complete")
                        .font(.caption)
                        .foregroundColor(textColor.opacity(0.7))
                }
                
                Spacer()
                
                ZStack {
                    Circle()
                        .stroke(
                            accentColor.opacity(0.2),
                            lineWidth: 8
                        )
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(stats.completionPercentage))
                        .stroke(
                            accentColor,
                            style: StrokeStyle(
                                lineWidth: 8,
                                lineCap: .round
                            )
                        )
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(stats.daysWritten)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(textColor)
                }
                .frame(width: 50, height: 50)
            }
        }
        .padding()
        .background(backgroundColor)
        .cornerRadius(12)
    }
}

#Preview {
    NavigationView {
        HabitsView(viewModel: WritingViewModel())
            .environmentObject(ThemeManager())
    }
} 