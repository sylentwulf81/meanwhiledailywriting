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
    @State private var isLogoAnimating = false
    @AppStorage("developerSettingsEnabled") private var developerSettingsEnabled = false
    @EnvironmentObject var viewModel: WritingViewModel
    
    // New state variables for passcode
    @State private var showingPasscodeEntry = false
    @State private var enteredPasscode = ""
    @State private var passcodeError = false
    private let correctPasscode = "549969" // Updated 6-digit passcode
    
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
                    // Add tap gesture to the logo/title section
                    .onTapGesture {
                        tapCount += 1
                        isLogoAnimating.toggle()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            isLogoAnimating = false
                        }
                        
                        if tapCount >= 7 { // Trigger after 7 taps
                            tapCount = 0 // Reset tap count
                            enteredPasscode = "" // Clear previous entry
                            passcodeError = false // Reset error state
                            showingPasscodeEntry = true // Show the passcode alert
                        }
                    }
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
                        NavigationLink(destination: DevelopmentSettingsView()
                            .environmentObject(viewModel)
                            .environmentObject(themeManager)) {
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
        // Add the alert modifier for passcode entry
        .alert("Developer Access", isPresented: $showingPasscodeEntry) {
            // SecureField for passcode input
            SecureField("Passcode", text: $enteredPasscode)
                .keyboardType(.numberPad)
            
            Button("Cancel") { tapCount = 0 } // Reset taps on cancel
            Button("Enter") {
                if enteredPasscode == correctPasscode {
                    // Use Task to defer state changes outside of view update cycle
                    Task {
                        // Wrap AppStorage property change in MainActor to ensure it's updated safely
                        await MainActor.run {
                            developerSettingsEnabled = true // Enable developer mode
                        }
                    }
                } else {
                    passcodeError = true
                    // Optionally keep the alert showing or provide feedback
                    // For now, it will just dismiss
                    tapCount = 0 // Reset taps on error
                }
            }
        } message: {
            Text("Enter the passcode to unlock developer settings." + (passcodeError ? "\nIncorrect passcode." : ""))
        }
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
    AboutView()
        .environmentObject(ThemeManager.shared)
        .environmentObject(WritingViewModel())
}


