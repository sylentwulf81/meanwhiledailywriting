import SwiftUI

struct EntryRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let entry: WritingEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Date row
            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Divider()
                .background(themeManager.currentTheme.subtitle.opacity(0.2))
                .padding(.vertical, 4)
            
            // Preview of content (now more prominent)
            let previewText = entry.content.prefix(100).trimmingCharacters(in: .whitespacesAndNewlines)
            if !previewText.isEmpty {
                Text(previewText)
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.text)
                    .lineLimit(2)
            }
            
            // Prompt row (now less prominent)
            Text(entry.prompt)
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .lineLimit(2)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(themeManager.currentTheme.subtitle.opacity(0.2), lineWidth: 1.5)
        )
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    EntryRowView(entry: WritingEntry(date: Date(), prompt: "Sample Prompt", content: "This is a sample entry content. It's quite long, so we'll limit it to 100 characters. This is a sample entry content. It's quite long, so we'll limit it to 100 characters."))
}
