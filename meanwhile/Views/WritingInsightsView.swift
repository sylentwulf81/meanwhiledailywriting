import SwiftUI

// Define a simplified struct to hold calculated insights locally
struct CalculatedInsights {
    let totalWordCount: Int
    let averageWordCount: Int
    let totalSessions: Int
    let mostProductiveDay: Int // 1-7 (weekday)
    let mostProductiveHour: Int // 0-23 (hour of day)
    let longestStreak: Int
    let currentStreak: Int
    // Removed averageSessionDuration
    
    // Helper computed properties for display
    var mostProductiveDayName: String {
        // Use 3-letter uppercase abbreviations
        let days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        guard mostProductiveDay >= 1 && mostProductiveDay <= 7 else { return "N/A" }
        return days[mostProductiveDay - 1]
    }
    
    var mostProductiveTimeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        guard let date = Calendar.current.date(bySettingHour: mostProductiveHour, minute: 0, second: 0, of: Date()) else { return "N/A" }
        return formatter.string(from: date)
    }
    
    // Default initializer for empty state
    init(totalWordCount: Int = 0, averageWordCount: Int = 0, totalSessions: Int = 0, 
         mostProductiveDay: Int = Calendar.current.component(.weekday, from: Date()), 
         mostProductiveHour: Int = 9, longestStreak: Int = 0, currentStreak: Int = 0) {
        self.totalWordCount = totalWordCount
        self.averageWordCount = averageWordCount
        self.totalSessions = totalSessions
        self.mostProductiveDay = mostProductiveDay
        self.mostProductiveHour = mostProductiveHour
        self.longestStreak = longestStreak
        self.currentStreak = currentStreak
    }
}

struct WritingInsightsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel() // Inject ViewModel
    @State private var insights: CalculatedInsights = CalculatedInsights() // Use new struct
    @State private var isRefreshing = false
    @State private var selectedTimeframe: TimeframeFilter = .week // Add state for timeframe
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header section
                headerSection
                
                // Timeframe Picker
                timeframePicker
                    .padding(.horizontal)
                    .padding(.bottom, 10) // Add some space below picker

                // Main stats section
                Group {
                    statsCardSection
                    
                    Divider()
                        .padding(.horizontal)
                    
                    productivitySection
                    
                    Divider()
                        .padding(.horizontal)
                    
                    // Remove streak section
                    // streakSection
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
            .padding(.bottom, 80)
        }
        .background(themeManager.currentTheme.background)
        .navigationTitle("Writing Insights")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await refreshInsights()
        }
        .task {
            await refreshInsights()
        }
    }
    
    // MARK: - View Components
    
    private var timeframePicker: some View {
        Picker("Timeframe", selection: $selectedTimeframe) {
            ForEach(TimeframeFilter.allCases, id: \.self) { timeframe in
                Text(timeframe.rawValue).tag(timeframe)
            }
        }
        .pickerStyle(.segmented)
        .onChange(of: selectedTimeframe) { _, _ in
            Task { await refreshInsights() } // Refresh when timeframe changes
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Text(headerTitle)
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text("\(insights.totalWordCount)")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundColor(themeManager.currentTheme.text)
            
            Text("words written")
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(themeManager.currentTheme.elementBackground)
    }
    
    private var statsCardSection: some View {
        VStack(spacing: 8) {
            Text("Statistics")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 4)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                statCard(title: "Avg. Words", value: "\(insights.averageWordCount)")
                statCard(title: "Writing Sessions", value: "\(insights.totalSessions)")
            }
        }
    }
    
    private var productivitySection: some View {
        VStack(spacing: 16) {
            Text("Productivity Patterns")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(alignment: .top, spacing: 20) {
                productivityCard(
                    title: "Best Day",
                    value: insights.mostProductiveDayName,
                    icon: "calendar"
                )
                .frame(maxHeight: .infinity)
                
                productivityCard(
                    title: "Best Time",
                    value: insights.mostProductiveTimeString,
                    icon: "clock"
                )
                .frame(maxHeight: .infinity)
            }
        }
    }
    
    // MARK: - Helper Views
    
    private func statCard(title: String, value: String) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text(value)
                .font(.system(.title2, design: .rounded))
                .fontWeight(.semibold)
                .foregroundColor(themeManager.currentTheme.text)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(themeManager.currentTheme.callout.opacity(0.3))
        .cornerRadius(12)
    }
    
    private func productivityCard(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundColor(themeManager.currentTheme.accent)
                .frame(width: 28, height: 28)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                
                Text(value)
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.text)
            }
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(themeManager.currentTheme.callout.opacity(0.3))
        .cornerRadius(12)
    }
    
    // MARK: - Actions
    
    private func refreshInsights() async {
        isRefreshing = true
        
        // Fetch ALL data directly
        let allEntries = viewModel.entries
        let habitsManager = HabitsManager.shared
        let currentStreak = habitsManager.currentStreak
        let longestStreak = habitsManager.longestStreak
        
        // Filter entries based on selected timeframe
        let calendar = Calendar.current
        let now = Date()
        var startDate: Date?
        
        switch selectedTimeframe {
        case .week:
            startDate = calendar.date(byAdding: .day, value: -7, to: now)
        case .month:
            // Get start of current month
            let components = calendar.dateComponents([.year, .month], from: now)
            startDate = calendar.date(from: components)
        case .year:
            // Get start of current year
            let components = calendar.dateComponents([.year], from: now)
            startDate = calendar.date(from: components)
        case .total:
            startDate = nil // No start date means include all
        }
        
        // Apply the date filter if startDate is not nil
        let filteredEntries = allEntries.filter { entry in
            if let start = startDate {
                return entry.date >= start
            } else {
                return true // Include all if startDate is nil (Total)
            }
        }
        
        // --- Calculations now use filteredEntries ---
        let totalSessions = filteredEntries.count
        let totalWordCount = filteredEntries.reduce(0) { $0 + $1.wordCount }
        let averageWordCount = totalSessions > 0 ? totalWordCount / totalSessions : 0
        
        // Calculate most productive day (weekday 1-7)
        let sessionsByDay = Dictionary(grouping: filteredEntries, by: { calendar.component(.weekday, from: $0.date) })
        let mostProductiveDay = sessionsByDay.max { a, b in a.value.count < b.value.count }?.key ?? calendar.component(.weekday, from: Date())
        
        // Calculate most productive hour (0-23)
        let sessionsByHour = Dictionary(grouping: filteredEntries, by: { calendar.component(.hour, from: $0.date) })
        let mostProductiveHour = sessionsByHour.max { a, b in a.value.count < b.value.count }?.key ?? 9 // Default 9 AM
        
        // Create the new insights struct
        insights = CalculatedInsights(
            totalWordCount: totalWordCount,
            averageWordCount: averageWordCount,
            totalSessions: totalSessions,
            mostProductiveDay: mostProductiveDay,
            mostProductiveHour: mostProductiveHour,
            longestStreak: longestStreak, // Note: Streaks are not timeframe-specific here
            currentStreak: currentStreak  // Note: Streaks are not timeframe-specific here
        )
        
        isRefreshing = false
    }
    
    // Helper computed property for the dynamic header title
    private var headerTitle: String {
        let now = Date()
        let formatter = DateFormatter()
        
        switch selectedTimeframe {
        case .week: return "Last 7 Days"
        case .month:
            formatter.dateFormat = "MMMM" // Format as full month name
            return formatter.string(from: now)
        case .year:
            formatter.dateFormat = "yyyy" // Format as year
            return formatter.string(from: now)
        case .total: return "All Time"
        }
    }
}

#Preview {
    NavigationStack {
        WritingInsightsView()
            .environmentObject(ThemeManager.shared)
            .environmentObject(WritingViewModel())
    }
} 