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
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(WritingMilestone.milestones(for: selectedCategory).filter { !$0.isHidden }) { milestone in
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
            .id(selectedCategory) // Force view redraw on category change
        }
        .sheet(item: $showingMilestoneDetail) { milestone in
            MilestoneDetailModal(milestone: milestone) {
                showingMilestoneDetail = nil
            }
            .environmentObject(themeManager)
        }
        .animation(.easeInOut, value: selectedCategory)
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
            Group {
                if milestone.isCustomIcon {
                    Image(milestone.iconName + (isAchieved ? "_unlocked" : "_locked"))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 60)
                } else {
                    Image(systemName: milestone.iconName)
                        .font(.system(size: 32))
                        .foregroundColor(isAchieved ? themeManager.currentTheme.accent : .gray)
                        .opacity(isAchieved ? 1 : 0.5)
                }
            }
            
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

class MilestoneModalViewModel: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var isAchieved: Bool = false
    @Published var progress: Double = 0
    @Published var showQuote: Bool = false
    @Published var error: Error? = nil
    let milestone: WritingMilestone
    
    init(milestone: WritingMilestone) {
        self.milestone = milestone
        load()
    }
    
    func load() {
        isLoading = true
        showQuote = false
        error = nil
        Task { @MainActor in
            if AchievementsManager.shared.unlockedAchievements.contains(milestone.id) {
                isAchieved = true
                progress = 1.0
                isLoading = false
                showQuote = true // Instantly show quote
            } else {
                do {
                    let habits = HabitsManager.shared
                    let current: Double
                    switch milestone.category {
                    case .streaks:
                        current = Double(habits.currentStreak)
                    case .lifetime:
                        current = Double(habits.lifetimeWritingDays)
                    case .special:
                        current = 0
                    }
                    isAchieved = try await milestone.isAchieved()
                    if milestone.requirement > 0 {
                        progress = min(current / Double(milestone.requirement), 1.0)
                    } else {
                        progress = isAchieved ? 1.0 : 0.0
                    }
                    isLoading = false
                    if isAchieved {
                        showQuote = true // Instantly show quote
                    }
                } catch {
                    self.error = error
                    isLoading = false
                }
            }
        }
    }
}

struct MilestoneDetailModal: View {
    @EnvironmentObject var themeManager: ThemeManager
    let milestone: WritingMilestone
    let dismissAction: () -> Void
    
    @State private var progress: Double = 0
    @State private var isAchieved: Bool = false
    @State private var showQuote: Bool = false
    @State private var error: Error?
    @State private var isLoading: Bool = false // Default to false
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            // Background that fills the entire screen
            themeManager.currentTheme.background.edgesIgnoringSafeArea(.all)

            if isLoading {
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: themeManager.currentTheme.accent))
            } else {
                VStack(spacing: 20) {
                    // Icon
                    Group {
                        if milestone.isCustomIcon {
                            GeometryReader { geometry in
                                Image(milestone.iconName + (isAchieved ? "_unlocked" : "_locked"))
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: min(geometry.size.width * 0.6, 180), height: min(geometry.size.width * 0.6, 180))
                                    .frame(maxWidth: .infinity) // Center the image
                            }
                            .frame(height: 180) // Increase the GeometryReader height to match
                        } else {
                            Image(systemName: milestone.iconName)
                                .font(.system(size: 90)) // Also increase SF Symbol size by 1.5x
                                .foregroundColor(isAchieved ? themeManager.currentTheme.accent : .gray)
                                .opacity(isAchieved ? 1 : 0.5)
                        }
                    }
                    .padding(.top, 60)
                    
                    // Title
                    Text(milestone.name)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.text)
                        .multilineTextAlignment(.center)
                    
                    // Description
                    Text(milestone.description)
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    // Status Section
                    VStack(spacing: 8) {
                        Text(isAchieved ? "Achieved!" : "In Progress")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(isAchieved ? themeManager.currentTheme.accent : themeManager.currentTheme.text)
                        
                        if !isAchieved {
                            ProgressView(value: progress)
                                .tint(themeManager.currentTheme.accent)
                                .padding(.horizontal, 40)
                            
                            Text("\(Int(progress * 100))% Complete")
                                .font(.subheadline)
                                .foregroundColor(themeManager.currentTheme.subtitle)
                        }
                    }
                    .padding(.vertical, 12)
                    
                    Spacer()
                    
                    // Quote Card - no animation, just show if achieved
                    if isAchieved {
                        let (quote, attribution) = getQuoteForMilestone(milestone)
                        QuoteCardView(quote: quote, attribution: attribution)
                            .padding(.top, 8)
                    }
                    
                    Spacer()
                }
                .padding()
                
                // Close Button
                HStack {
                    Spacer()
                    Button(action: dismissAction) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(themeManager.currentTheme.subtitle.opacity(0.6))
                            .background(Circle().fill(themeManager.currentTheme.background.opacity(0.6)))
                    }
                    .padding()
                }
            }
        }
        .task(id: milestone.id) {
            // Reset state for new modal presentation
            error = nil
            // If achievement is already unlocked locally, skip loading
            if AchievementsManager.shared.unlockedAchievements.contains(milestone.id) {
                isAchieved = true
                progress = 1.0
                isLoading = false
                showQuote = true
            } else {
                isLoading = true
                showQuote = false
                await updateProgress()
                isLoading = false
                if isAchieved {
                    showQuote = true
                }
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
                current = 0
            }
            
            isAchieved = try await milestone.isAchieved()
            
            if milestone.requirement > 0 {
                progress = min(current / Double(milestone.requirement), 1.0)
            } else {
                progress = isAchieved ? 1.0 : 0.0
            }
            
        } catch {
            self.error = error
            print("Error updating milestone progress: \(error)")
        }
    }
}

struct QuoteCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    let quote: String
    let attribution: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "quote.opening")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(themeManager.currentTheme.accent.opacity(0.7))
            
            Text(quote)
                .font(.system(.body, design: .serif))
                .italic()
                .foregroundColor(themeManager.currentTheme.text)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)
            
            Text("— \(attribution)")
                .font(.system(.footnote, design: .serif))
                .fontWeight(.medium)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(EdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20))
        .background(themeManager.currentTheme.elementBackground.opacity(0.7))
        .cornerRadius(16)
    }
}

fileprivate func getQuoteForMilestone(_ milestone: WritingMilestone) -> (String, String) {
    switch milestone.id {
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
        return ("Don't tell me the moon is shining; show me the glint of light on broken glass.", "Anton Chekhov")
    case "lifetime_1000":
        return ("The purpose of a writer is to keep civilization from destroying itself.", "Albert Camus")
    // First-genre unlocks
    case "first_personal":
        return ("We write to taste life twice, in the moment and in retrospect.", "Anaïs Nin")
    case "first_mystery":
        return ("The world is full of obvious things which nobody by any chance ever observes.", "Arthur Conan Doyle")
    case "first_sci-fi":
        return ("Any sufficiently advanced technology is indistinguishable from magic.", "Arthur C. Clarke")
    case "first_fantasy":
        return ("Not all those who wander are lost.", "J. R. R. Tolkien")
    case "first_romance":
        return ("Whatever our souls are made of, his and mine are the same.", "Emily Brontë")
    case "first_horror":
        return ("Monsters are real, and ghosts are real too. They live inside us, and sometimes, they win.", "Stephen King")
    case "first_super-hero":
        return ("With great power comes great responsibility.", "Stan Lee")
    case "first_poetry":
        return ("Poetry is when an emotion has found its thought and the thought has found words.", "Robert Frost")
    // Hidden anniversary
    case "anniv_2026_04_01":
        return ("What we call the beginning is often the end. And to make an end is to make a beginning.", "T. S. Eliot")
    default:
        return ("Keep writing. Your story matters.", "Meanwhile")
    }
}

#Preview {
    NavigationStack {
        MilestonesView()
            .environmentObject(ThemeManager.shared)
    }
} 