import SwiftUI

struct WritingAreaView: View {
    @Binding var text: String
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Your Writing")
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            TextEditor(text: $text)
                .padding()
                .background(themeManager.currentTheme.elementBackground)
                .cornerRadius(8)
                .foregroundColor(themeManager.currentTheme.text)
        }
        .padding(.horizontal)
    }
} 