import SwiftUI

// First define the TabItem helper struct
struct TabItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let tag: Int
}

// Then define the TabBar that uses it
struct TabBar: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var themeManager: ThemeManager
    // Add state property to force view updates
    @State private var themeRefreshID = UUID()
    
    private let tabs = [
        TabItem(title: "Journal", icon: "book.closed", tag: 0),
        TabItem(title: "Favorites", icon: "heart", tag: 1),
        TabItem(title: "Progress", icon: "chart.bar.xaxis", tag: 2),
        TabItem(title: "Guides", icon: "lightbulb", tag: 3),
        TabItem(title: "Settings", icon: "gear", tag: 4)
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // Top separator line
            Divider()
                .overlay(themeManager.effectiveTheme.subtitle.opacity(0.2))
            
            // Main tab bar content
            HStack(spacing: 0) {
                ForEach(tabs) { tab in
                    tabButton(tab)
                }
            }
            .frame(height: 49)
        }
        .background(themeManager.effectiveTheme.background)
        .id(themeRefreshID) // Use ID to force redraw when theme changes
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ThemePreviewChanged"))) { _ in
            // Instead of sending objectWillChange, update the ID to force a refresh
            themeRefreshID = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ThemeApplied"))) { _ in
            // Instead of sending objectWillChange, update the ID to force a refresh
            themeRefreshID = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ThemeChanged"))) { _ in
            // Instead of sending objectWillChange, update the ID to force a refresh
            themeRefreshID = UUID()
        }
    }
    
    private func tabButton(_ tab: TabItem) -> some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = tab.tag
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 22, weight: selectedTab == tab.tag ? .semibold : .regular))
                
                Text(tab.title)
                    .font(.system(size: 10, weight: selectedTab == tab.tag ? .medium : .regular))
            }
            .foregroundColor(selectedTab == tab.tag ? themeManager.effectiveTheme.accent : themeManager.effectiveTheme.subtitle)
            .frame(maxWidth: .infinity, minHeight: 49)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    TabBar(selectedTab: .constant(0))
        .environmentObject(ThemeManager.shared)
} 
