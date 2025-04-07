import SwiftUI

struct MilestonesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var selectedCategory: MilestoneCategory = .streaks
    @State private var showingMilestoneDetail: WritingMilestone?
    
    // Grid layout
    private let columns = [
        GridItem(.adaptive(minimum: 150, maximum: 170), spacing: 16)
    ]
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Category Picker
                Picker("Category", selection: $selectedCategory) {
                    ForEach(MilestoneCategory.allCases, id: \.self) { category in
                        Text(category.rawValue)
                            .tag(category)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                
                // Milestones Grid
                TabView(selection: $selectedCategory) {
                    ForEach(MilestoneCategory.allCases, id: \.self) { category in
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(WritingMilestone.milestones(for: category)) { milestone in
                                    MilestoneCard(milestone: milestone)
                                        .onTapGesture {
                                            showingMilestoneDetail = milestone
                                        }
                                }
                            }
                            .padding(.horizontal)
                            .padding(.top, 8)
                            .padding(.bottom, 30)
                        }
                        .tag(category)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
        }
        .navigationTitle("Milestones")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $showingMilestoneDetail) { milestone in
            MilestoneDetailView(milestone: milestone)
        }
    }
}

struct MilestoneCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let milestone: WritingMilestone
    @State private var progress: Double = 0
    @State private var isAchieved: Bool = false
    @State private var error: Error?
    
    var body: some View {
        VStack(spacing: 12) {
            // Icon
            Image(systemName: milestone.iconName)
                .font(.system(size: 32))
                .foregroundColor(isAchieved ? themeManager.currentTheme.accent : .gray)
                .opacity(isAchieved ? 1 : 0.5)
            
            // Title
            Text(milestone.name)
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
                .multilineTextAlignment(.center)
                .lineLimit(1)
            
            // Description
            Text(milestone.description)
                .font(.caption)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            
            // Progress indicator for unachieved milestones
            if !isAchieved {
                ProgressView(value: progress)
                    .tint(themeManager.currentTheme.accent)
                    .padding(.top, 4)
                
                Text("\(Int(progress * 100))%")
                    .font(.caption2)
                    .foregroundColor(themeManager.currentTheme.subtitle)
            }
        }
        .padding()
        .frame(height: 180)
        .frame(maxWidth: .infinity)
        .background(themeManager.currentTheme.elementBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isAchieved ? themeManager.currentTheme.accent : Color.clear,
                    lineWidth: 2
                )
        )
        .task {
            await updateProgress()
        }
        // Add refresh on notification
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("HabitsDataChanged"))) { _ in
            Task {
                WritingMilestone.clearAchievementCache() // Clear cache first
                await updateProgress()
            }
        }
        .alert("Error", isPresented: .constant(error != nil)) {
            Button("OK") {
                error = nil
            }
        } message: {
            if let error = error {
                Text(error.localizedDescription)
            }
        }
    }
    
    private func updateProgress() async {
        do {
            let habits = HabitsManager.shared
            let current: Double
            
            switch milestone.category {
            case .streaks:
                current = Double(habits.currentStreak)
            case .lifetime:
                current = Double(habits.lifetimeWritingDays)
            case .special:
                current = 0 // Special achievements don't have numeric progress this way
            }
            
            // Get achievement status
            isAchieved = try await milestone.isAchieved()
            
            // Calculate progress (remove the 0.99 cap)
            if milestone.requirement > 0 {
                progress = current / Double(milestone.requirement)
            } else {
                progress = isAchieved ? 1.0 : 0.0 // Handle potential division by zero or requirement 0
            }
            
        } catch {
            self.error = error
            print("Error updating milestone progress: \(error)")
        }
    }
}

struct MilestoneDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    let milestone: WritingMilestone
    @State private var progress: Double = 0
    @State private var isAchieved: Bool = false
    @State private var error: Error?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Large Icon
                    Image(systemName: milestone.iconName)
                        .font(.system(size: 64))
                        .foregroundColor(isAchieved ? themeManager.currentTheme.accent : .gray)
                        .opacity(isAchieved ? 1 : 0.5)
                    
                    // Title
                    Text(milestone.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.text)
                    
                    // Description
                    Text(milestone.description)
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    // Status
                    VStack(spacing: 8) {
                        Text(isAchieved ? "Achieved!" : "In Progress")
                            .font(.headline)
                            .foregroundColor(isAchieved ? themeManager.currentTheme.accent : themeManager.currentTheme.text)
                        
                        if !isAchieved {
                            ProgressView(value: progress)
                                .tint(themeManager.currentTheme.accent)
                                .padding(.horizontal)
                            
                            Text("\(Int(progress * 100))% Complete")
                                .font(.subheadline)
                                .foregroundColor(themeManager.currentTheme.subtitle)
                        }
                    }
                    .padding()
                    .background(themeManager.currentTheme.elementBackground)
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Quote Card (specific to this milestone)
                    if isAchieved {
                        let (quote, attribution) = getQuoteForMilestone(milestone)
                        QuoteCardView(quote: quote, attribution: attribution)
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .background(themeManager.currentTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .task {
            await updateProgress()
        }
        // Add refresh on notification
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("HabitsDataChanged"))) { _ in
            Task {
                WritingMilestone.clearAchievementCache() // Clear cache first
                await updateProgress()
            }
        }
        .alert("Error", isPresented: .constant(error != nil)) {
            Button("OK") {
                error = nil
            }
        } message: {
            if let error = error {
                Text(error.localizedDescription)
            }
        }
    }
    
    private func updateProgress() async {
        do {
            let habits = HabitsManager.shared
            let current: Double
            
            switch milestone.category {
            case .streaks:
                current = Double(habits.currentStreak)
            case .lifetime:
                current = Double(habits.lifetimeWritingDays)
            case .special:
                current = 0 // Special achievements don't have numeric progress this way
            }
            
            // Get achievement status
            isAchieved = try await milestone.isAchieved()
            
            // Calculate progress (remove the 0.99 cap)
            if milestone.requirement > 0 {
                progress = current / Double(milestone.requirement)
            } else {
                progress = isAchieved ? 1.0 : 0.0 // Handle potential division by zero or requirement 0
            }
            
        } catch {
            self.error = error
            print("Error updating milestone progress: \(error)")
        }
    }
    
    // Function to get a specific quote for each milestone
    private func getQuoteForMilestone(_ milestone: WritingMilestone) -> (String, String) {
        // Define quotes based on milestone id or name
        switch milestone.id {
        // Streak milestones
        case "streak_1":
            return ("The journey of a thousand miles begins with one step.", "Lao Tzu")
        case "streak_3":
            return ("The scariest moment is always just before you start.", "Stephen King")
        case "streak_7":
            return ("You can't wait for inspiration. You have to go after it with a club.", "Jack London")
        case "streak_14":
            return ("If you want to be a writer, you must do two things above all others: read a lot and write a lot.", "Stephen King")
        case "streak_30":
            return ("I write to discover what I know.", "Flannery O'Connor")
        case "streak_50":
            return ("Write hard and clear about what hurts.", "Ernest Hemingway")
        case "streak_100":
            return ("Start writing, no matter what. The water does not flow until the faucet is turned on.", "Louis L'Amour")
        case "streak_365":
            return ("A year from now you may wish you had started today.", "Karen Lamb")
        
        // Lifetime milestones
        case "lifetime_1":
            return ("The first draft is just you telling yourself the story.", "Terry Pratchett")
        case "lifetime_10":
            return ("A professional writer is an amateur who didn't quit.", "Richard Bach")
        case "lifetime_25":
            return ("There is no greater agony than bearing an untold story inside you.", "Maya Angelou")
        case "lifetime_50":
            return ("If there's a book that you want to read, but it hasn't been written yet, then you must write it.", "Toni Morrison")
        case "lifetime_100":
            return ("A word after a word after a word is power.", "Margaret Atwood")
        case "lifetime_250":
            return ("You can always edit a bad page. You can't edit a blank page.", "Jodi Picoult")
        case "lifetime_500":
            return ("The purpose of a writer is to keep civilization from destroying itself.", "Albert Camus")
        case "lifetime_1000":
            return ("A thousand words a day is a book a year.", "Stephen King")
        
        // Special milestones
        case "early_bird":
            return ("The early bird catches the worm.", "English Proverb")
        case "night_owl":
            return ("Night is the time to listen to the whispering of your own heart.", "Katherine Center")
        case "weekend_warrior":
            return ("Weekends are a bit like rainbows; they look good from a distance but disappear when you get up close to them.", "John Shirley")
        case "perfect_week":
            return ("A week is a long time in writing.", "Adapted from Harold Wilson")
        case "monthly_master":
            return ("Thirty days hath September, April, June, and November.", "Traditional Rhyme")
        case "seasonal_scribe":
            return ("To everything there is a season, and a time to every purpose under the heaven.", "Ecclesiastes 3:1")
        case "comeback_king":
            return ("It's never too late to be what you might have been.", "George Eliot")
        case "double_session":
            return ("Double the pleasure, double the fun.", "M&M's Slogan")
        
        // Default quote if milestone ID is not recognized
        default:
            return ("The only way to do great work is to love what you do.", "Steve Jobs")
        }
    }
}

struct QuoteCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    // Quote and attribution passed in from parent
    let quote: String
    let attribution: String
    
    var body: some View {
        VStack(spacing: 12) {
            // Quote icon
            Image(systemName: "quote.opening")
                .font(.system(size: 24))
                .foregroundColor(themeManager.currentTheme.accent.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Quote text
            Text(quote)
                .font(.system(size: 18, weight: .medium, design: .serif))
                .italic()
                .foregroundColor(themeManager.currentTheme.text)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 8)
            
            // Attribution
            Text("— \(attribution)")
                .font(.system(size: 14, weight: .medium, design: .serif))
                .foregroundColor(themeManager.currentTheme.subtitle)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding()
        .background(themeManager.currentTheme.elementBackground)
        .cornerRadius(12)
    }
}

#Preview {
    NavigationStack {
        MilestonesView()
            .environmentObject(ThemeManager.shared)
    }
} 
