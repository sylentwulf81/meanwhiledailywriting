import SwiftUI

struct CompletedCheckmarkView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let isCompleted: Bool
    
    var body: some View {
        if isCompleted {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.system(size: 16))
        }
    }
} 