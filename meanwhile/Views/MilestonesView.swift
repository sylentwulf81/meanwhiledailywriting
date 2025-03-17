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
        ScrollView {
            VStack(spacing: 20) {
                // Category Picker
                Picker("Category", selection: $selectedCategory) {
                    ForEach(MilestoneCategory.allCases, id: \.self) { category in
                        Text(category.rawValue)
                            .tag(category)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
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
                        }
                        .tag(category)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(minHeight: 600)
            }
            .padding(.vertical)
        }
        .background(themeManager.currentTheme.background.ignoresSafeArea())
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
    
    var body: some View {
        VStack(spacing: 12) {
            // Icon
            Image(systemName: milestone.iconName)
                .font(.system(size: 32))
                .foregroundColor(milestone.isAchieved ? themeManager.currentTheme.accent : .gray)
                .opacity(milestone.isAchieved ? 1 : 0.5)
            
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
            if !milestone.isAchieved {
                let progress = progressTowardsMilestone(milestone)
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
                    milestone.isAchieved ? themeManager.currentTheme.accent : Color.clear,
                    lineWidth: 2
                )
        )
    }
    
    private func progressTowardsMilestone(_ milestone: WritingMilestone) -> Double {
        let current: Double
        switch milestone.category {
        case .streaks:
            current = Double(HabitsManager.shared.currentStreak)
        case .lifetime:
            current = Double(HabitsManager.shared.lifetimeWritingDays)
        case .special:
            return 0
        }
        return min(current / Double(milestone.requirement), 0.99)
    }
}

struct MilestoneDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    let milestone: WritingMilestone
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Large Icon
                    Image(systemName: milestone.iconName)
                        .font(.system(size: 64))
                        .foregroundColor(milestone.isAchieved ? themeManager.currentTheme.accent : .gray)
                        .opacity(milestone.isAchieved ? 1 : 0.5)
                    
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
                        Text(milestone.isAchieved ? "Achieved!" : "In Progress")
                            .font(.headline)
                            .foregroundColor(milestone.isAchieved ? themeManager.currentTheme.accent : themeManager.currentTheme.text)
                        
                        if !milestone.isAchieved {
                            let progress = progressTowardsMilestone(milestone)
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
                    if milestone.isAchieved {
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
    }
    
    private func progressTowardsMilestone(_ milestone: WritingMilestone) -> Double {
        let current: Double
        switch milestone.category {
        case .streaks:
            current = Double(HabitsManager.shared.currentStreak)
        case .lifetime:
            current = Double(HabitsManager.shared.lifetimeWritingDays)
        case .special:
            return 0
        }
        return min(current / Double(milestone.requirement), 0.99)
    }
    
    // Function to get a specific quote for each milestone
    private func getQuoteForMilestone(_ milestone: WritingMilestone) -> (String, String) {
        // Define quotes based on milestone id or name
        switch milestone.id {
        // Streak milestones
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
            
        // Lifetime milestones
        case "lifetime_10":
            return ("A professional writer is an amateur who didn't quit.", "Richard Bach")
        case "lifetime_30":
            return ("There is no greater agony than bearing an untold story inside you.", "Maya Angelou")
        case "lifetime_50":
            return ("If there's a book that you want to read, but it hasn't been written yet, then you must write it.", "Toni Morrison")
        case "lifetime_100":
            return ("A word after a word after a word is power.", "Margaret Atwood")
        case "lifetime_365":
            return ("You can always edit a bad page. You can't edit a blank page.", "Jodi Picoult")
            
        // Special milestones
        case "early_bird":
            return ("The first draft of anything is shit.", "Ernest Hemingway")
        case "night_owl":
            return ("Night is the time to listen to the whispering of your own heart.", "Katherine Center")
            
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
    NavigationView {
        MilestonesView()
            .environmentObject(ThemeManager())
    }
} 