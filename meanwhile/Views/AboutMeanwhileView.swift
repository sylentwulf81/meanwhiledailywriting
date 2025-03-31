//
//  AboutMeanwhileView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

// ver 1.0 Mulholland
// ver 2.0 Sunset
// ver 3.0 Rodeo
// ver 4.0 Melrose
// ver 5.0 Cypress

import SwiftUI

struct AboutView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var tapCount = 0
    @State private var navigateToDevelopment = false
    @State private var isLogoAnimating = false
    @AppStorage("developerSettingsEnabled") private var developerSettingsEnabled = false
    @ObservedObject var viewModel: WritingViewModel
    
    // version information
    let appName: String = "Meanwhile"
    let appVersion = AppVersionHistory.currentVersion.version
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()
            
            List {
                // App Icon and Name
                Section {
                    HStack {
                        Image(uiImage: getAppIcon())
                            .resizable()
                            .frame(width: 60, height: 60)
                            .cornerRadius(12)
                        
                        VStack(alignment: .leading) {
                            Text(appName)
                                .font(.title2)
                                .bold()
                                .foregroundColor(themeManager.currentTheme.title)
                            
                            Text("A place to write...")
                                .font(.subheadline)
                                .foregroundColor(themeManager.currentTheme.subtitle)
                        }
                        .padding(.leading, 8)
                    }
                    .listRowBackground(themeManager.currentTheme.background)
                }
                
                // Links
                Section {
                    NavigationLink(destination: VersionView()) {
                        HStack {
                            Text("Version Info")
                                .foregroundColor(themeManager.currentTheme.title)
                            Spacer()
                            Text(appVersion)
                                .foregroundColor(themeManager.currentTheme.subtitle)
                        }
                    }
                    .listRowBackground(themeManager.currentTheme.background)
                    
                    NavigationLink(destination: CreditsView()) {
                        Text("Credits")
                            .foregroundColor(themeManager.currentTheme.title)
                    }
                    .listRowBackground(themeManager.currentTheme.background)
                    
                    if developerSettingsEnabled {
                        NavigationLink(destination: DevelopmentSettingsView(viewModel: viewModel)) {
                            Text("Development")
                                .foregroundColor(themeManager.currentTheme.title)
                        }
                        .listRowBackground(themeManager.currentTheme.background)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("About")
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

#Preview {
    AboutView(viewModel: WritingViewModel())
        .environmentObject(ThemeManager())
}


