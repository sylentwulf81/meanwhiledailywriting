//
//  GuidesView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/26/25.
//

import SwiftUI

/// GuidesView & related views — refactored to group card and helper subviews for clarity.

/// Main guide list view displaying all available writing guides in a scrollable list.
struct GuidesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var completionManager = GuideCompletionManager.shared
    let guides = GuideData.guides
    
    var body: some View {
        ZStack {
            themeManager.effectiveTheme.background.ignoresSafeArea()
            
            List {
                ForEach(0..<guides.count, id: \.self) { index in
                    let guide = guides[index]
                    NavigationLink(destination:
                        GuideDetailView(
                            guide: guide,
                            completionManager: completionManager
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
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 12, trailing: 0))
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Writing Guides")
        .navigationBarTitleDisplayMode(.large)
    }
}

/// Detail view for a guide section showing introduction and its subsections.
struct GuideDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let guide: GuideSection
    @ObservedObject var completionManager: GuideCompletionManager
    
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
                        completionManager: completionManager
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
    @ObservedObject var completionManager: GuideCompletionManager
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Heading
                HStack {
                    Text(subsection.heading)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)
                    
                    CompletedCheckmarkView(isCompleted: completionManager.isSubsectionCompleted(subsection.id))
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

/// View for rendering bullet points with index-based coloring.
struct BulletPointCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let point: BulletPoint
    let index: Int
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(colorForIndex(index))
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            
            VStack(alignment: .leading) {
                Text(point.title)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.currentTheme.title)
                if !point.description.isEmpty {
                    Text(point.description)
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 4)
    }
    
    private func colorForIndex(_ index: Int) -> Color {
        let colors: [Color] = [
            themeManager.currentTheme.accent,
            Color.purple.opacity(0.8),
            Color.green.opacity(0.8),
            Color.orange.opacity(0.8)
        ]
        return colors[index % colors.count]
    }
}

/// Card representing a top-level guide in the list.
struct GuideCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let guide: GuideSection
    let index: Int
    @ObservedObject var completionManager: GuideCompletionManager

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(guide.title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)

                    if completionManager.isGuideCompleted(guide.id) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 20))
                            .padding(.leading, 8)
                    }
                }
                .padding(.bottom, 4)

                Text(guide.introduction)
                    .font(.subheadline)
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .lineLimit(2)
            }
        }
        .padding()
        .background(themeManager.effectiveTheme.elementBackground)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

/// Card representing a subsection within a guide's detail view.
struct SubsectionCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let subsection: GuideSubsection
    let index: Int
    @ObservedObject var completionManager: GuideCompletionManager
    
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
                    
                    CompletedCheckmarkView(isCompleted: completionManager.isSubsectionCompleted(subsection.id))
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

#if DEBUG
struct GuidesView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            GuidesView()
                .environmentObject(ThemeManager.shared)
        }
    }
}
#endif
