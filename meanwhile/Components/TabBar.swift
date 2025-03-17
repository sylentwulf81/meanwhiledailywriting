import SwiftUI

struct TabBar: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var themeManager: ThemeManager
    
    // Tab items configuration
    private let tabs = [
        TabItem(title: "Journal", icon: "book.pages", tag: 0),
        TabItem(title: "Collection", icon: "pin.circle", tag: 1),
        TabItem(title: "Habits", icon: "flame.fill", tag: 2),
        TabItem(title: "Guides", icon: "book.fill", tag: 3),
        TabItem(title: "Settings", icon: "gearshape.fill", tag: 4)
    ]
    
    var body: some View {
        ZStack(alignment: .top) {
            // Main tab bar background
            themeManager.currentTheme.callout
            
            // Add a shorter gradient at the top for smoother transition
            LinearGradient(
                gradient: Gradient(
                    colors: [
                        themeManager.currentTheme.background,
                        themeManager.currentTheme.background.opacity(0.8),
                        themeManager.currentTheme.background.opacity(0.3),
                        themeManager.currentTheme.callout.opacity(0.5)
                    ]
                ),
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 15) // Reduced height from 25 to 15
            .offset(y: -15) // Reduced offset from -24 to -15
            
            // Tab bar content
            HStack {
                ForEach(tabs) { tab in
                    Spacer()
                    
                    tabButton(tab)
                    
                    Spacer()
                }
            }
            .padding(.top, 5) // Reduced from 10 to 5
        }
        .frame(height: 55) // Reduced height from 65 to 55
    }
    
    private func tabButton(_ tab: TabItem) -> some View {
        Button(action: {
            withAnimation {
                selectedTab = tab.tag
            }
        }) {
            VStack(spacing: 4) { // Reduced spacing from 6 to 4
                Image(systemName: tab.icon)
                    .font(.system(size: 22))
                
                Text(tab.title.localized)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .foregroundColor(selectedTab == tab.tag ? themeManager.currentTheme.accent : themeManager.currentTheme.subtitle)
        }
    }
}

// Helper struct for tab items
struct TabItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let tag: Int
}

#Preview {
    TabBar(selectedTab: .constant(0))
        .environmentObject(ThemeManager.shared)
} 