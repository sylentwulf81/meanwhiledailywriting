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
        VStack(alignment: .leading, spacing: 10) {
            // Header: date + mode pill
            HStack(alignment: .firstTextBaseline) {
                Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(themeManager.currentTheme.title)
                Spacer()
                WritingModeIndicator(entry: entry)
            }

            // Body preview (2–3 lines)
            let previewText = entry.content.trimmingCharacters(in: .whitespacesAndNewlines)
            if !previewText.isEmpty {
                Text(previewText)
                    .font(.body)
                    .foregroundColor(themeManager.currentTheme.text)
                    .lineLimit(3)
            }

            // Meta row: genre + word count
            HStack(spacing: 8) {
                GenreIndicator(entry: entry)
                WordCountIndicator(entry: entry)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(themeManager.currentTheme.subtitle.opacity(0.8))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(themeManager.effectiveTheme.elementBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(themeManager.effectiveTheme.accent.opacity(0.12), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
                .blendMode(.overlay)
        )
        .shadow(color: themeManager.effectiveTheme.accent.opacity(0.15), radius: 8, y: 2)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }
}

#Preview {
    EntryRowView(entry: WritingEntry(date: Date(), prompt: "Sample Prompt", content: "This is a sample entry content. This is what a prompt might look like when viewed in the live app", genre1: "Personal"))
}
