import SwiftUI

struct WritingInsightsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var insights: WeeklyInsights = WeeklyInsights(
        totalWordCount: 0,
        averageWordCount: 0,
        totalSessions: 0,
        mostProductiveDay: Calendar.current.component(.weekday, from: Date()),
        mostProductiveHour: 9,
        longestStreak: 0,
        currentStreak: 0,
        averageSessionDuration: 0
    )
    @State private var isRefreshing = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header section
                headerSection
                
                // Main stats section
                Group {
                    statsCardSection
                    
                    Divider()
                        .padding(.horizontal)
                    
                    productivitySection
                    
                    Divider()
                        .padding(.horizontal)
                    
                    streakSection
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
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Text("Last 7 Days")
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
                statCard(title: "Avg. Session", value: insights.averageSessionDurationString)
            }
        }
    }
    
    private var productivitySection: some View {
        VStack(spacing: 16) {
            Text("Productivity Patterns")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 20) {
                productivityCard(
                    title: "Best Day",
                    value: insights.mostProductiveDayName,
                    icon: "calendar"
                )
                
                productivityCard(
                    title: "Best Time",
                    value: insights.mostProductiveTimeString,
                    icon: "clock"
                )
            }
        }
    }
    
    private var streakSection: some View {
        VStack(spacing: 16) {
            Text("Writing Consistency")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 20) {
                productivityCard(
                    title: "Current Streak",
                    value: "\(insights.currentStreak) days",
                    icon: "flame.fill"
                )
                
                productivityCard(
                    title: "Longest Streak",
                    value: "\(insights.longestStreak) days",
                    icon: "trophy.fill"
                )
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
        // Artificial delay to show refresh indicator
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        insights = await WritingInsightsManager.shared.getWeeklyInsights()
        isRefreshing = false
    }
}

#Preview {
    NavigationView {
        WritingInsightsView()
            .environmentObject(ThemeManager())
    }
} 