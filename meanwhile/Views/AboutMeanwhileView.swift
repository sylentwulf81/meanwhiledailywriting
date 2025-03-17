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
                // Logo section with the secret tap feature
                HStack {
                    Spacer()
                    VStack {
                        Image(uiImage: getAppIcon())
                            .resizable()
                            .frame(width: 80, height: 80)
                            .cornerRadius(16)
                            .shadow(color: isLogoAnimating ? themeManager.currentTheme.accent : Color.clear, 
                                   radius: isLogoAnimating ? 15 : 0)
                            .scaleEffect(isLogoAnimating ? 1.1 : 1.0)
                            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isLogoAnimating)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                tapCount += 1
                                if tapCount >= 3 {
                                    developerSettingsEnabled = true
                                    
                                    // Micro-celebration
                                    isLogoAnimating = true
                                    
                                    // Haptic feedback
                                    let generator = UINotificationFeedbackGenerator()
                                    generator.notificationOccurred(.success)
                                    
                                    // Reset animation after a delay
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                        isLogoAnimating = false
                                    }
                                }
                            }
                        
                        Text(appName)
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.title)
                    }
                    Spacer()
                }
                .listRowBackground(themeManager.currentTheme.background)
                
                // Name row (without tap feature)
                HStack {
                    Text("Name")
                        .foregroundColor(themeManager.currentTheme.title)
                    Spacer()
                    Text(appName)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
                .listRowBackground(themeManager.currentTheme.background)
                
                // tappable row using NavigationLink (display new view in place)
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


