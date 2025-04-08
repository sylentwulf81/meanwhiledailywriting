//
//  VersionView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 3/1/25.
//

import SwiftUI

struct VersionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Current version header
                    currentVersionHeader
                    
                    Divider()
                        .background(themeManager.currentTheme.subtitle)
                        .padding(.vertical, 8)
                    
                    // Version history
                    Text("Version History")
                        .font(.title2.bold())
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.top)
                    
                    versionsListView
                }
                .padding()
            }
        }
        .navigationTitle("App Versions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    dismiss()
                }) {
                    Text("Done")
                        .foregroundColor(themeManager.currentTheme.accent)
                }
            }
        }
    }
    
    // displays the current version information
    private var currentVersionHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                // App icon
                Image(uiImage: getAppIcon())
                    .resizable()
                    .frame(width: 80, height: 80)
                    .cornerRadius(16)
                    .shadow(color: themeManager.currentTheme.accent.opacity(0.3), radius: 4, x: 0, y: 2)
                
                VStack(alignment: .leading, spacing: 4) {
                    // Logo text with easter egg
                    LogoWithEasterEgg()
                    
                    Text(AppVersionHistory.formattedCurrentVersion)
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                    
                    Text("Released: \(AppVersionHistory.formattedReleaseDate)")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
                .padding(.leading, 8)
            }
            
            // Current version description - format with sections
            formatVersionArrays(AppVersionHistory.currentVersion)
                .padding()
                .background(themeManager.currentTheme.elementBackground)
                .cornerRadius(12)
        }
    }
    
    // Logo with easter egg animation
    private struct LogoWithEasterEgg: View {
        @EnvironmentObject var themeManager: ThemeManager
        @State private var isAnimating = false
        @State private var tapCount = 0
        
        var body: some View {
            Text("meanwhile...")
                .font(.title.bold())
                .foregroundColor(themeManager.currentTheme.title)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .shadow(color: getGlowColor(), radius: isAnimating ? 15 : 0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isAnimating)
                .onTapGesture {
                    // Trigger the animation
                    isAnimating = true
                    
                    // Increment the secret tap counter
                    tapCount += 1
                    
                    // Schedule the end of the animation
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        isAnimating = false
                    }
                }
        }
        
        // Easter egg: color changes after multiple taps
        private func getGlowColor() -> Color {
            switch tapCount % 7 {
            case 0: return themeManager.currentTheme.accent
            case 1: return .blue
            case 2: return .purple
            case 3: return .red
            case 4: return .orange
            case 5: return .yellow
            case 6: return .green
            default: return themeManager.currentTheme.accent
            }
        }
    }
    
    // displays historical versions 
    private var versionsListView: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(AppVersionHistory.versionGroups.dropFirst()) { group in
                VStack(alignment: .leading, spacing: 16) {
                    // Group header
                    Text(group.title)
                        .font(.title3.bold())
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.top, 8)
                    
                    // Versions in this group
                    ForEach(group.versions) { version in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                // Version info with rounded badge
                                HStack(spacing: 8) {
                                    Text("v\(version.version)")
                                        .font(.headline)
                                        .foregroundColor(themeManager.currentTheme.background)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(themeManager.currentTheme.accent)
                                        .cornerRadius(8)
                                    
                                    if let name = version.name {
                                        Text(name)
                                            .font(.headline)
                                            .foregroundColor(themeManager.currentTheme.title)
                                    }
                                }
                                
                                Spacer()
                                
                                // Date with subtle background
                                Text(formattedDate(version.releaseDate))
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(themeManager.currentTheme.elementBackground)
                                    .cornerRadius(6)
                                    .foregroundColor(themeManager.currentTheme.subtitle)
                            }
                            
                            // Format version notes directly using arrays
                            formatVersionArrays(version)
                            
                            if version.id != group.versions.last?.id {
                                Divider()
                                    .background(themeManager.currentTheme.subtitle.opacity(0.3))
                                    .padding(.top, 12)
                            }
                        }
                        .padding(.leading, 8)
                    }
                    
                    // Group divider
                    if group.id != AppVersionHistory.versionGroups.last?.id {
                        Divider()
                            .background(themeManager.currentTheme.subtitle.opacity(0.5))
                            .padding(.vertical, 16)
                    }
                }
            }
        }
    }
    
    // Helper to format version notes using the arrays
    private func formatVersionArrays(_ version: VersionInfo) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // General features section (if any)
            if !version.generalFeatures.isEmpty {
                featureSection(title: "Updates", features: version.generalFeatures, iconName: "star.fill")
            }
            
            // User features section (if any)
            if !version.userFeatures.isEmpty {
                featureSection(title: "User Features", features: version.userFeatures, iconName: "person.fill")
            }
            
            // Developer features section (if any)
            if !version.developerFeatures.isEmpty {
                featureSection(title: "Developer Features", features: version.developerFeatures, iconName: "hammer.fill")
            }
        }
    }
    
    // Helper to create a feature section
    private func featureSection(title: String, features: [String], iconName: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Section header
            HStack(spacing: 8) {
                Image(systemName: iconName)
                    .foregroundColor(themeManager.currentTheme.accent)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.title)
            }
            
            // Features as bullet points
            ForEach(features, id: \.self) { feature in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundColor(themeManager.currentTheme.accent)
                    
                    Text(feature)
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, 4)
                .padding(.bottom, 4)
            }
        }
    }
    
    // Helper to format dates consistently
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
    
    private func getAppIcon() -> UIImage {
        // Try loading the icon by the name used in the project settings
        if let icon = UIImage(named: "DisplayAppIcon") {
            return icon
        }
        
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let iconFiles = primaryIcon["CFBundleIconFiles"] as? [String],
           let lastIcon = iconFiles.last {
            return UIImage(named: lastIcon) ?? UIImage()
        }
        
        // Fallback if icon not found in the usual way
        if let iconsDictionary = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primaryIconDictionary = iconsDictionary["CFBundlePrimaryIcon"] as? [String: Any],
           let iconName = primaryIconDictionary["CFBundleIconName"] as? String {
            return UIImage(named: iconName) ?? UIImage()
        }
        
        // Try loading directly from the asset catalog
        if let icon = UIImage(named: "meanwhile_logo_2") {
            return icon
        }
        
        return UIImage(systemName: "pencil.line") ?? UIImage()
    }
}

#Preview {
    NavigationView {
        VersionView()
            .environmentObject(ThemeManager())
    }
}
