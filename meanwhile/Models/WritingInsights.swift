import Foundation

struct WritingSession: Codable, Identifiable {
    let id: UUID
    let date: Date
    let wordCount: Int
    let duration: TimeInterval
    let timeOfDay: Date // Just for tracking hour/minute
    let dayOfWeek: Int // 1 = Sunday, 7 = Saturday
    
    init(wordCount: Int, duration: TimeInterval, date: Date = Date()) {
        self.id = UUID()
        self.date = date
        self.wordCount = wordCount
        self.duration = duration
        self.timeOfDay = date
        self.dayOfWeek = Calendar.current.component(.weekday, from: date)
    }
}

struct WeeklyInsights: Codable {
    let totalWordCount: Int
    let averageWordCount: Int
    let totalSessions: Int
    let mostProductiveDay: Int // 1-7 (weekday)
    let mostProductiveHour: Int // 0-23 (hour of day)
    let longestStreak: Int
    let currentStreak: Int
    let averageSessionDuration: TimeInterval
    
    // For UI rendering
    var mostProductiveDayName: String {
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        return days[mostProductiveDay - 1]
    }
    
    var mostProductiveTimeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(bySettingHour: mostProductiveHour, minute: 0, second: 0, of: Date()) ?? Date()
        return formatter.string(from: date)
    }
    
    var averageSessionDurationString: String {
        let minutes = Int(averageSessionDuration / 60)
        return "\(minutes) min"
    }
}

class WritingInsightsManager {
    static let shared = WritingInsightsManager()
    
    private let sessionsKey = "writingSessionsData"
    private var sessions: [WritingSession] = []
    
    private init() {
        loadSessions()
    }
    
    func recordSession(wordCount: Int, duration: TimeInterval) {
        let session = WritingSession(wordCount: wordCount, duration: duration)
        sessions.append(session)
        saveSessions()
    }
    
    // Method to add a pre-created session (for seed data)
    func addSession(_ session: WritingSession) {
        sessions.append(session)
        saveSessions()
    }
    
    func getWeeklyInsights() async -> WeeklyInsights {
        let calendar = Calendar.current
        let oneWeekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        
        let weekSessions = sessions.filter { $0.date >= oneWeekAgo }
        
        // Default values if no sessions
        guard !weekSessions.isEmpty else {
            // Get streak data for default case too
            let habits = await HabitsManager.shared
            let currentStreak = await habits.currentStreak
            let longestStreak = await habits.longestStreak
            
            return WeeklyInsights(
                totalWordCount: 0,
                averageWordCount: 0,
                totalSessions: 0,
                mostProductiveDay: calendar.component(.weekday, from: Date()),
                mostProductiveHour: 9, // Default to 9am
                longestStreak: longestStreak,
                currentStreak: currentStreak,
                averageSessionDuration: 0
            )
        }
        
        // Calculate insights
        let totalWords = weekSessions.reduce(0) { $0 + $1.wordCount }
        let avgWords = totalWords / max(1, weekSessions.count)
        
        // Find most productive day
        let sessionsByDay = Dictionary(grouping: weekSessions, by: { $0.dayOfWeek })
        let mostProductiveDay = sessionsByDay
            .sorted { $0.value.reduce(0, { $0 + $1.wordCount }) > $1.value.reduce(0, { $0 + $1.wordCount }) }
            .first?.key ?? calendar.component(.weekday, from: Date())
        
        // Find most productive hour
        let sessionsByHour = Dictionary(grouping: weekSessions, by: { calendar.component(.hour, from: $0.timeOfDay) })
        let mostProductiveHour = sessionsByHour
            .sorted { $0.value.reduce(0, { $0 + $1.wordCount }) > $1.value.reduce(0, { $0 + $1.wordCount }) }
            .first?.key ?? 9
        
        // Calculate session duration average
        let totalDuration = weekSessions.reduce(0) { $0 + $1.duration }
        let avgDuration = totalDuration / Double(weekSessions.count)
        
        // Streak calculation from HabitsManager
        let habits = await HabitsManager.shared
        let currentStreak = await habits.currentStreak
        let longestStreak = await habits.longestStreak
        
        return WeeklyInsights(
            totalWordCount: totalWords,
            averageWordCount: avgWords,
            totalSessions: weekSessions.count,
            mostProductiveDay: mostProductiveDay,
            mostProductiveHour: mostProductiveHour,
            longestStreak: longestStreak,
            currentStreak: currentStreak,
            averageSessionDuration: avgDuration
        )
    }
    
    // MARK: - Persistence
    
    private func saveSessions() {
        if let encoded = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(encoded, forKey: sessionsKey)
        }
    }
    
    private func loadSessions() {
        if let data = UserDefaults.standard.data(forKey: sessionsKey),
           let decoded = try? JSONDecoder().decode([WritingSession].self, from: data) {
            sessions = decoded
        }
    }
    
    func clearData() {
        sessions = []
        UserDefaults.standard.removeObject(forKey: sessionsKey)
    }
} 