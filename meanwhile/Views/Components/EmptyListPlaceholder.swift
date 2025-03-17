import SwiftUI

struct EmptyListPlaceholder: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text("No entries found")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.title)
            
            Text("Try changing your search or filter")
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .padding()
    }
} 