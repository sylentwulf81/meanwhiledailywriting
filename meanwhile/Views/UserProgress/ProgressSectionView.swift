import SwiftUI

struct ProgressSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    var body: some View {
        Section {
            NavigationLink(destination: MilestonesView()) {
                Label("Milestones", systemImage: "trophy.fill")
            }
            
            NavigationLink(destination: UserProgressView()) {
                Label("Writing Habits", systemImage: "chart.bar")
            }
            
            NavigationLink(destination: WritingInsightsView()) {
                Label("Writing Insights", systemImage: "chart.line.uptrend.xyaxis")
            }
        } header: {
            Text("Progress & Stats")
                .foregroundColor(themeManager.currentTheme.title)
        }
    }
} 