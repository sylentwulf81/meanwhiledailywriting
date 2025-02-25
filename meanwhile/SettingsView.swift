//
//  SettingsView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

import SwiftUI
import UIKit

struct SettingsView: View {
    // Add the environment object for theme management
    @EnvironmentObject var themeManager: ThemeManager
    
    @AppStorage("minimumWordCountEnabled") var isMinimumWordCountEnabled = false
    @AppStorage("minimumWordCountValue") var minimumWordCountValue: Int = 100
    
    @State private var darkModeEnabled = false;
    @State private var useSystemDefaultsEnabled = false;
    @State private var developerSettingsEnabled = false;
    @State private var developerMenuDisplay = false;
    @State private var showDeveloperModeAlert = false;
    
    // Initialize daily word count
    @State private var selectedWordCountOption: Int = UserDefaults.standard.integer(forKey: "dailyWordCountOption") == 0 ? 1 : UserDefaults.standard.integer(forKey: "dailyWordCountOption")
    
    var darkModeImage: String {
        switch themeManager.currentTheme {
        case .system: return "sun.max"
        case .light: return "sun.fill"
        case .dark: return "moon.fill"
        }
    }
    
    let wordCountOptions: [Int: Int] = [
        1: 100,
        2: 250,
        3: 500,
        4: 1000
    ]
    
    var body: some View {
        Form {
            Section(header: Text("Display Settings"), footer: Text("This will override the default system behaviour.")) {
                Picker("Color Scheme", selection: Binding(
                    get: { self.themeManager.currentTheme.rawValue },
                    set: { newValue in
                        if let theme = AppTheme(rawValue: newValue) {
                            self.themeManager.setTheme(theme)
                        }
                    }
                )) {
                    Text("System Default").tag(AppTheme.system.rawValue)
                    Text("Light").tag(AppTheme.light.rawValue)
                    Text("Dark").tag(AppTheme.dark.rawValue)
                }
            }
            
            
            Section(header: Text("Writing Settings")) {
                // Will allow the user to select / edit their daily word count
                Picker(selection: $selectedWordCountOption, label: Text("Daily Word Count")) {
                    Text("100").tag(1)
                    Text("250").tag(2)
                    Text("500").tag(3)
                    Text("1000").tag(4)
                }
                .onChange(of: selectedWordCountOption) { oldValue, newValue in
                    let actualWordCount = wordCountOptions[newValue] ?? 100
                    UserDefaults.standard.set(actualWordCount, forKey: "dailyWordCount")
                    UserDefaults.standard.set(newValue, forKey: "dailyWordCountOption")
                    print("Current word count: \(actualWordCount)")
                }
                Toggle("Enable Minimum Word Count", isOn: $isMinimumWordCountEnabled)
                if (isMinimumWordCountEnabled) {
                    HStack(spacing: 0) {
                        Text("Minumum Word Count: \(minimumWordCountValue)").frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "info.circle").frame(maxWidth: .infinity, alignment: .trailing)
                    }
 
                }

            }
            
            // Developer settings section
            Section(header: Text("Developer Settings"), footer: Text("These settings should only be used for debugging and testing while the app is in Alpha. Do not use in production. Some debugging settings may cause the app to crash or cause system instability.")) {
                Toggle("Enable Developer Settings", isOn: $developerSettingsEnabled)
                    .onChange(of: developerSettingsEnabled) { oldValue, newValue in
                        if newValue {
                            showDeveloperModeAlert = true
                        }
                    }
                    .alert("Developer Mode Enabled", isPresented: $showDeveloperModeAlert) {
                        Button("OK") {}
                    }
            }
            
            if developerSettingsEnabled {
                Section(header: Text("System Developer Settings")) {
                    Text("Advance Date")
                    Text("Reset Date to Today")
                    Text("Reset All User Data")
                    Text("Break Word Count Limit")
                }
                Section(header: Text("Display Developer Settings")) {
                    Button("Force Light Mode") {
                        themeManager.setTheme(.light)
                    }
                    Button("Force Dark Mode") {
                        themeManager.setTheme(.dark)
                    }
                }
            }
            
            Section(header: Text("Information")) {
                NavigationLink("About Meanwhile", destination: AboutView())
                NavigationLink("Inspiration", destination: AboutInspirationView())
            }
        }
        .navigationTitle("Settings")
    }
}

// For preview only
#Preview {
    NavigationStack {
        SettingsView()
            .environmentObject(ThemeManager())
    }
}
