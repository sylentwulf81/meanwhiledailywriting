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
    
    private let tabs = [
        TabItem(title: "Journal", icon: "book.pages", tag: 0),
        TabItem(title: "Collection", icon: "pin.circle", tag: 1),
        TabItem(title: "Habits", icon: "flame.fill", tag: 2),
        TabItem(title: "Guides", icon: "book.fill", tag: 3),
        TabItem(title: "Settings", icon: "gearshape.fill", tag: 4)
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // Top separator line
            Divider()
                .overlay(themeManager.currentTheme.subtitle.opacity(0.2))
            
            // Main tab bar content
            HStack(spacing: 0) {
                ForEach(tabs) { tab in
                    tabButton(tab)
                }
            }
            .frame(height: 49)
        }
        .background(themeManager.currentTheme.background)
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
                
                Text(tab.title.localized)
                    .font(.system(size: 10, weight: selectedTab == tab.tag ? .medium : .regular))
            }
            .foregroundColor(selectedTab == tab.tag ? themeManager.currentTheme.accent : themeManager.currentTheme.subtitle)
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
