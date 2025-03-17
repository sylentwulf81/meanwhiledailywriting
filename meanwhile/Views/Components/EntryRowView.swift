import SwiftUI

struct EntryRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let entry: WritingEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(formatDate(entry.date))
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Text(entry.prompt)
                .font(.headline)
                .foregroundColor(themeManager.currentTheme.text)
                .lineLimit(2)
            
            let previewText = entry.content.prefix(100).trimmingCharacters(in: .whitespacesAndNewlines)
            if !previewText.isEmpty {
                Text(previewText)
                    .font(.body)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 8)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
} 