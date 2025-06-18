//
//  GuidesView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/26/25.
//

import SwiftUI

/// GuidesView & related views — refactored to group card and helper subviews for clarity.

/// Main guide list view displaying all available writing guides in a scrollable list.
struct GuidesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var completionManager = GuideCompletionManager.shared
    let guides = GuideData.guides
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ForEach(0..<guides.count, id: \.self) { index in
                    let guide = guides[index]
                    NavigationLink(destination:
                        GuideDetailView(
                            guide: guide,
                            completionManager: completionManager,
                            onComplete: {
                                completionManager.markGuideAsCompleted(guide.id)
                            }
                        )
                    ) {
                        GuideCard(
                            guide: guide,
                            index: index,
                            completionManager: completionManager
                        )
                        .environmentObject(themeManager)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.vertical)
            .padding(.bottom, 80)
        }
        .background(themeManager.effectiveTheme.background)
        .scrollContentBackground(.hidden)
        .navigationTitle("Guides")
        .navigationBarTitleDisplayMode(.large)
    }
}

/// Detail view for a guide section showing introduction and its subsections.
struct GuideDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let guide: GuideSection
    let completionManager: GuideCompletionManager
    let onComplete: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Introduction section
                Text(guide.introduction)
                    .foregroundColor(themeManager.currentTheme.text)
                    .padding([.horizontal, .top])
                
                // List of subsections
                ForEach(0..<guide.subsections.count, id: \.self) { index in
                    let subsection = guide.subsections[index]
                    NavigationLink(destination: SubsectionDetailView(
                        subsection: subsection,
                        completionManager: completionManager,
                        onComplete: onComplete
                    )) {
                        SubsectionCard(
                            subsection: subsection,
                            index: index,
                            completionManager: completionManager
                        )
                        .environmentObject(themeManager)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal)
                }
            }
            .padding(.bottom)
        }
        .background(themeManager.effectiveTheme.background)
        .navigationTitle(guide.title)
    }
}

/// Detail view for a subsection showing heading, paragraphs, bullet points, and completion option.
struct SubsectionDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let subsection: GuideSubsection
    let completionManager: GuideCompletionManager
    let onComplete: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Heading
                HStack {
                    Text(subsection.heading)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)
                    
                    if completionManager.isSubsectionCompleted(subsection.id) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(themeManager.currentTheme.accent)
                            .font(.system(size: 20))
                    }
                }
                .padding(.bottom, 8)
                
                // Paragraphs with callout cards
                ForEach(subsection.paragraphs) { paragraph in
                    ParagraphView(paragraph: paragraph)
                        .environmentObject(themeManager)
                }
                
                // Bullet points section if there are any
                if !subsection.bulletPoints.isEmpty {
                    Text("Key Points")
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.top, 16)
                        .padding(.bottom, 8)
                    
                    ForEach(subsection.bulletPoints) { point in
                        BulletPointCard(
                            point: point,
                            index: subsection.bulletPoints.firstIndex(where: { $0.id == point.id }) ?? 0
                        )
                        .environmentObject(themeManager)
                    }
                }
                
                // Conclusion if present
                if !subsection.conclusion.isEmpty {
                    Text("In Summary")
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.top, 16)
                        .padding(.bottom, 4)
                    
                    Text(subsection.conclusion)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding(.bottom, 8)
                }
                
                // Mark as complete button
                if !completionManager.isSubsectionCompleted(subsection.id) {
                    Button(action: {
                        completionManager.markSubsectionAsCompleted(subsection.id)
                        onComplete()
                    }) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Mark as Complete")
                        }
                        .foregroundColor(themeManager.currentTheme.accent)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(themeManager.effectiveTheme.elementBackground)
                        .cornerRadius(10)
                    }
                    .padding(.top, 20)
                }
            }
            .padding()
        }
        .background(themeManager.effectiveTheme.background)
        .navigationTitle(subsection.title)
    }
}

/// View for rendering paragraphs and their callout cards.
struct ParagraphView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let paragraph: GuideParagraph
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Main paragraph text
            Text(paragraph.text)
                .foregroundColor(themeManager.currentTheme.text)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 4)
            
            // Callout card if present
            if let callout = paragraph.callout {
                CalloutCardView(callout: callout)
                    .environmentObject(themeManager)
            }
        }
        .padding(.bottom, 8)
    }
}

/// View for rendering callout cards with icon and color based on type.
struct CalloutCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let callout: CalloutCard
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon based on callout type
            Image(systemName: iconForType(callout.type))
                .foregroundColor(colorForType(callout.type))
                .font(.system(size: 20))
                .frame(width: 24, height: 24)
            
            // Callout text
            Text(callout.text)
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(themeManager.effectiveTheme.elementBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(colorForType(callout.type).opacity(0.3), lineWidth: 1)
        )
    }
    
    // Get icon for callout type
    private func iconForType(_ type: CalloutCard.CalloutType) -> String {
        switch type {
        case .insight:
            return "lightbulb.fill"
        case .tip:
            return "star.fill"
        case .quote:
            return "text.quote"
        case .warning:
            return "exclamationmark.triangle.fill"
        }
    }
    
    // Get color for callout type
    private func colorForType(_ type: CalloutCard.CalloutType) -> Color {
        switch type {
        case .insight:
            return themeManager.currentTheme.accent
        case .tip:
            return Color.green
        case .quote:
            return Color.purple
        case .warning:
            return Color.orange
        }
    }
}

//
// MARK: - GuidesView Subviews & Helpers
//
private extension GuidesView {
    
    /// Card view representing a guide section in the main list.
    struct GuideCard: View {
        @EnvironmentObject var themeManager: ThemeManager
        
        let guide: GuideSection
        let index: Int
        let completionManager: GuideCompletionManager
        
        var body: some View {
            HStack(alignment: .center, spacing: 0) {
                cardDecoration
                    .frame(width: 12)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(guide.title)
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.title)
                        
                        if completionManager.isGuideCompleted(guide.id) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(themeManager.currentTheme.accent)
                                .font(.system(size: 16))
                        }
                    }
                    
                    Text(guide.introduction)
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .lineLimit(2)
                    
                    Text("\(guide.subsections.count) topics")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
                .padding(.vertical, 16)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Image(systemName: "chevron.right")
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .padding(.trailing, 16)
            }
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 2)
            .padding(.horizontal)
        }
        
        private var cardDecoration: some View {
            let colors: [[Color]] = [
                [themeManager.currentTheme.accent.opacity(0.7), themeManager.currentTheme.accent.opacity(0.5)],
                [Color.purple.opacity(0.7), Color.pink.opacity(0.5)],
                [Color.green.opacity(0.7), Color.mint.opacity(0.5)],
                [Color.orange.opacity(0.7), Color.yellow.opacity(0.5)],
                [Color.indigo.opacity(0.7), Color.blue.opacity(0.5)]
            ]
            let colorIndex = index % colors.count
            let colorPair = colors[colorIndex]
            return LinearGradient(
                gradient: Gradient(colors: colorPair),
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

//
// MARK: - GuideDetailView Subviews & Helpers
//
private extension GuideDetailView {
    
    /// Card view representing a subsection in the guide detail list.
    struct SubsectionCard: View {
        @EnvironmentObject var themeManager: ThemeManager
        
        let subsection: GuideSubsection
        let index: Int
        let completionManager: GuideCompletionManager
        
        var body: some View {
            HStack(alignment: .center, spacing: 0) {
                Rectangle()
                    .fill(colorForIndex(index))
                    .frame(width: 8)
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(subsection.title)
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.title)
                        
                        if completionManager.isSubsectionCompleted(subsection.id) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(themeManager.currentTheme.accent)
                                .font(.system(size: 16))
                        }
                    }
                    
                    if !subsection.paragraphs.isEmpty {
                        Text(subsection.paragraphs[0].text)
                            .font(.subheadline)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                            .lineLimit(2)
                    }
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Image(systemName: "chevron.right")
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .padding(.trailing, 16)
            }
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(10)
            .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
            .padding(.horizontal)
        }
        
        private func colorForIndex(_ index: Int) -> Color {
            let colors: [Color] = [
                themeManager.currentTheme.accent,
                Color.purple.opacity(0.8),
                Color.green.opacity(0.8),
                Color.orange.opacity(0.8),
                Color.indigo.opacity(0.8)
            ]
            let colorIndex = index % colors.count
            return colors[colorIndex]
        }
    }
}

//
// MARK: - SubsectionDetailView Subviews & Helpers
//
private extension SubsectionDetailView {
    
    /// Card view representing a bullet point in the subsection detail.
    struct BulletPointCard: View {
        @EnvironmentObject var themeManager: ThemeManager
        
        let point: BulletPoint
        let index: Int
        
        var body: some View {
            HStack(alignment: .top, spacing: 0) {
                Rectangle()
                    .fill(colorForIndex(index))
                    .frame(width: 4)
                
                VStack(alignment: .leading, spacing: 6) {
                    if point.description.isEmpty {
                        Text(point.title)
                            .foregroundColor(themeManager.currentTheme.text)
                            .padding(.vertical, 4)
                    } else {
                        Text(point.title)
                            .fontWeight(.semibold)
                            .foregroundColor(themeManager.currentTheme.title)
                        Text(point.description)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(themeManager.effectiveTheme.elementBackground)
            .cornerRadius(8)
            .shadow(color: Color.black.opacity(0.05), radius: 1, x: 0, y: 1)
        }
        
        private func colorForIndex(_ index: Int) -> Color {
            let colors: [Color] = [
                themeManager.currentTheme.accent,
                Color.purple,
                Color.green,
                Color.orange,
                Color.indigo,
                Color.pink,
                Color.teal
            ]
            let colorIndex = index % colors.count
            return colors[colorIndex]
        }
    }
}

//
// MARK: - Preview
//

// Note: GuidesView must be used within a NavigationStack (or NavigationView) for navigation titles to work correctly.
#Preview {
    NavigationStack {
        GuidesView()
            .environmentObject(ThemeManager())
    }
}
