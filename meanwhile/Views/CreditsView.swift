//
//  CreditsView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/27/25.
//

import SwiftUI

struct CreditsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    
    let appVersion = AppVersionHistory.currentVersion.version
    let buildNumber = AppVersionHistory.currentVersion.buildNumber
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 30) {
                    // App logo and version
                    VStack(spacing: 10) {
                        Image(uiImage: getAppIcon())
                            .resizable()
                            .frame(width: 80, height: 80)
                            .cornerRadius(16)
                        
                        Text("meanwhile...")
                            .font(.title.bold())
                            .foregroundColor(themeManager.currentTheme.title)
                        
                        Text("Version \(appVersion) (\(buildNumber))")
                            .font(.subheadline)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    .padding(.top, 30)
                    
                    // Creators section
                    creditSection(
                        title: "Created and Developed by",
                        credits: [
                            CreditItem(name: "Damien Lavizzo", role: "Developer & Designer")
                        ]
                    )
                    
                    // Development team
                    creditSection(
                        title: "Development Team",
                        credits: [
                            CreditItem(name: "Tracy Lavizzo", role: "Design Consultant"),
                            CreditItem(name: "Joe Reeve", role: "Technical Consultant"),
                            CreditItem(name: "Jésus Rivera", role: "Technical Consultant")
                        ]
                    )
                    
                    // Special thanks
                    creditSection(
                        title: "Special Thanks",
                        credits: [
                            CreditItem(name: "William Brammer", role: "Alpha Testing / Feature Ideation"),
                            CreditItem(name: "Kayleigh O'Neill", role: "Alpha Testing / Feature Ideation"),
                        ]
                    )
                    
                    // Open source acknowledgements
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Libraries and Dependencies")
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.title)
                            .padding(.bottom, 4)
                        
                        ForEach(["Swift Markdown UI", "Google Utilities", "Freepik Image Assets"], id: \.self) { library in
                            HStack {
                                Text("• \(library)")
                                    .font(.subheadline)
                                    .foregroundColor(themeManager.currentTheme.text)
                                Spacer()
                            }
                        }
                        
                        Button("View All Licenses") {
                            // Action to show detailed licenses
                        }
                        .font(.footnote)
                        .foregroundColor(themeManager.currentTheme.accent)
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    
                    // Copyright notice
                    Text("© 2025 meanwhile. All rights reserved.")
                        .font(.footnote)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .padding(.vertical, 30)
                }
                .padding()
            }
        }
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    dismiss()
                } label: {
                    Text("Done")
                        .foregroundColor(themeManager.currentTheme.accent)
                }
            }
        }
    }
    
    @ViewBuilder
    private func creditSection(title: String, credits: [CreditItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .padding(.bottom, 4)
                .foregroundColor(themeManager.currentTheme.title)
            
            ForEach(credits) { credit in
                VStack(alignment: .leading, spacing: 2) {
                    Text(credit.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(themeManager.currentTheme.text)
                    
                    if !credit.role.isEmpty {
                        Text(credit.role)
                            .font(.caption)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }
    
    private func getAppIcon() -> UIImage {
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
        
        return UIImage(systemName: "pencil.line") ?? UIImage()
    }
}

struct CreditItem: Identifiable { // credits blueprint
    let id = UUID()
    let name: String
    let role: String
}

#Preview {
    NavigationStack {
        CreditsView()
            .environmentObject(ThemeManager())
    }
}
