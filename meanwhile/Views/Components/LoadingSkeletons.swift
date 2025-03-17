import SwiftUI

struct LoadingSkeletons: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        ForEach(0..<5, id: \.self) { _ in
            VStack(alignment: .leading, spacing: 8) {
                Text("Loading...")
                    .font(.headline)
                    .redacted(reason: .placeholder)
                
                Text("This is placeholder text for loading state")
                    .font(.body)
                    .redacted(reason: .placeholder)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(themeManager.currentTheme.elementBackground)
            .cornerRadius(8)
            .padding(.horizontal)
            .padding(.vertical, 4)
            .shimmer(themeManager.currentTheme.accent.opacity(0.3))
        }
    }
} 