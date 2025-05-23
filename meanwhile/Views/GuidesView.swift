//
//  GuidesView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/26/25.
//

import SwiftUI

// Main guide list view
struct GuidesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var completionManager = GuideCompletionManager.shared
    let guides = GuideData.guides
    
    var body: some View {
        NavigationStack {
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
                            guideCard(guide: guide, index: index)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.vertical)
                .padding(.bottom, 80)
            }
            .navigationTitle("Writing Guides")
            .background(themeManager.currentTheme.background)
        }
    }
    
    // Card view for each guide section
    private func guideCard(guide: GuideSection, index: Int) -> some View {
        HStack(alignment: .center, spacing: 0) {
            // Left color bar
            cardDecoration(for: index)
                .frame(width: 12)
            
            // Content area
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
            
            // Right arrow
            Image(systemName: "chevron.right")
                .foregroundColor(themeManager.currentTheme.subtitle)
                .padding(.trailing, 16)
        }
        .background(themeManager.currentTheme.elementBackground)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 2)
        .padding(.horizontal)
    }
    
    // Generate different decoration for each card
    private func cardDecoration(for index: Int) -> some View {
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

// Detail view for a guide section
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
                        subsectionCard(subsection: subsection, index: index)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal)
                }
            }
            .padding(.bottom)
        }
        .navigationTitle(guide.title)
        .background(themeManager.currentTheme.background)
    }
    
    // Card view for each subsection
    private func subsectionCard(subsection: GuideSubsection, index: Int) -> some View {
        HStack(alignment: .center, spacing: 0) {
            // Left color bar (removed icon for cleaner look)
            Rectangle()
                .fill(colorForIndex(index))
                .frame(width: 8)
            
            // Content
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
                
                // Check if paragraphs exist first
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
            
            // Right arrow
            Image(systemName: "chevron.right")
                .foregroundColor(themeManager.currentTheme.subtitle)
                .padding(.trailing, 16)
        }
        .background(themeManager.currentTheme.elementBackground)
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
        .padding(.horizontal)
    }
    
    // Generate different colors for each card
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

// Detail view for a subsection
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
                }
                
                // Bullet points section if there are any
                if !subsection.bulletPoints.isEmpty {
                    Text("Key Points")
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.top, 16)
                        .padding(.bottom, 8)
                    
                    ForEach(subsection.bulletPoints) { point in
                        bulletPointCard(point: point, index: subsection.bulletPoints.firstIndex(where: { $0.id == point.id }) ?? 0)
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
                        .background(themeManager.currentTheme.elementBackground)
                        .cornerRadius(10)
                    }
                    .padding(.top, 20)
                }
            }
            .padding()
        }
        .navigationTitle(subsection.title)
        .background(themeManager.currentTheme.background)
    }
    
    // Card view for each bullet point
    private func bulletPointCard(point: BulletPoint, index: Int) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // Colored indicator
            Rectangle()
                .fill(colorForIndex(index))
                .frame(width: 4)
            
            // Content
            VStack(alignment: .leading, spacing: 6) {
                // Using the BulletPoint struct fields
                if point.description.isEmpty {
                    // Just title, no description
                    Text(point.title)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding(.vertical, 4)
                } else {
                    // Title with description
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
        .background(themeManager.currentTheme.elementBackground)
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.05), radius: 1, x: 0, y: 1)
    }
    
    // Generate different colors for each bullet point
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

// View for rendering paragraphs and their callout cards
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
            }
        }
        .padding(.bottom, 8)
    }
}

// View for rendering callout cards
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
        .background(themeManager.currentTheme.elementBackground)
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

#Preview {
    GuidesView()
        .environmentObject(ThemeManager())
}
