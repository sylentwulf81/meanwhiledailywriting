import SwiftUI

private struct WritingModeIndicator: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    var body: some View {
        Text(entry.writingModeDisplayName())
            .font(.caption2.weight(.semibold))
            .foregroundColor(textColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(modeColor)
            )
    }
    
    private var modeColor: Color {
        switch entry.writingMode {
        case .dailyHabit:
            return Color(hex: "#084708") // Static green for Daily Habit
        case .storyteller:
            return .orange
        case .freewrite:
            return .purple
        }
    }
    
    private var textColor: Color {
        switch entry.writingMode {
        case .dailyHabit:
            return .white // Always white text for Daily Habit
        default:
            return themeManager.currentTheme.text
        }
    }
}

private struct GenreIndicator: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    private var displayGenre: String {
        if let genreString = entry.genre1, let genre = PromptGenre(rawValue: genreString) {
            return genre.displayName
        } else {
            return "Legacy"
        }
    }
    
    var body: some View {
        Text(displayGenre)
            .font(.caption2.weight(.semibold))
            .foregroundColor(themeManager.currentTheme.text)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(themeManager.currentTheme.elementBackground)
                    .overlay(
                        Capsule()
                            .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
                    )
            )
    }
}

private struct WordCountIndicator: View {
    let entry: WritingEntry
    @EnvironmentObject var themeManager: ThemeManager
    
    private var calculatedWordCount: Int {
        let components = entry.content.components(separatedBy: .whitespacesAndNewlines)
        return components.filter { !$0.isEmpty }.count
    }
    
    var body: some View {
        Text("\(calculatedWordCount) words")
            .font(.caption2.weight(.semibold))
            .foregroundColor(themeManager.currentTheme.text)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(themeManager.currentTheme.elementBackground)
                    .overlay(
                        Capsule()
                            .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
                    )
            )
    }
}

struct EntryRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let entry: WritingEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.subheadline)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                Spacer()
                WritingModeIndicator(entry: entry)
            }
            
            Divider()
                .background(themeManager.currentTheme.subtitle.opacity(0.2))
                .padding(.vertical, 4)
            
            // Preview of content (keep this)
            let previewText = entry.content.prefix(100).trimmingCharacters(in: .whitespacesAndNewlines)
            if !previewText.isEmpty {
                Text(previewText)
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.text)
                    .lineLimit(2)
            }
            
            // Three pills row: Genre and Word Count
            HStack(spacing: 8) {
                GenreIndicator(entry: entry)
                WordCountIndicator(entry: entry)
                Spacer()
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(themeManager.effectiveTheme.elementBackground)
        )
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
    EntryRowView(entry: WritingEntry(date: Date(), prompt: "Sample Prompt", content: "This is a sample entry content. This is what a prompt might look like when viewed in the live app", genre1: "Personal"))
}
