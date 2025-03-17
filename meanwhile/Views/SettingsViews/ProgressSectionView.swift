import SwiftUI

struct ProgressSectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Section {
            NavigationLink {
                MilestonesView()
            } label: {
                Label("Milestones", systemImage: "trophy.fill")
            }
            
            NavigationLink {
                HabitsView(viewModel: WritingViewModel())
            } label: {
                Label("Writing Habits", systemImage: "chart.bar")
            }
            
            NavigationLink {
                WritingInsightsView()
            } label: {
                Label("Writing Insights", systemImage: "chart.line.uptrend.xyaxis")
            }
            
        } header: {
            Text("Progress & Stats")
                .foregroundColor(themeManager.currentTheme.title)
        }
    }
} 