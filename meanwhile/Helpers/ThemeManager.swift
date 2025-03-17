//
//  ThemeManager.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

import SwiftUI
import Combine

class ThemeManager: ObservableObject {
    // Shared instance for app-wide use
    static let shared = ThemeManager()
    
    // Dictionary of all available themes
    private var themes: [String: ThemeProtocol] = [:]
    
    // Currently selected theme
    @Published private(set) var currentTheme: ThemeProtocol
    
    // Initialize with default themes
    init() {
        // Register all available themes
        let systemTheme = SystemTheme()
        let mulhollandTheme = MulhollandTheme()
        let goldenHourTheme = GoldenHourTheme()
        let inlandEmpireTheme = InlandEmpireTheme()
        let burbankTheme = BurbankTheme()
        let champernowneTheme = ChampernowneTheme()
        let popStarTheme = PopStarTheme()
        let thisIsTheGirlTheme = ThisIsTheGirlTheme()
        
        // Add themes to dictionary for lookup
        themes[systemTheme.id] = systemTheme
        themes[mulhollandTheme.id] = mulhollandTheme
        themes[goldenHourTheme.id] = goldenHourTheme
        themes[inlandEmpireTheme.id] = inlandEmpireTheme
        themes[burbankTheme.id] = burbankTheme
        themes[champernowneTheme.id] = champernowneTheme
        themes[popStarTheme.id] = popStarTheme
        themes[thisIsTheGirlTheme.id] = thisIsTheGirlTheme
        
        // Load saved theme or use default
        let savedThemeId = UserDefaults.standard.string(forKey: "selectedThemeId") ?? "system"
        currentTheme = themes[savedThemeId] ?? systemTheme
        
        // Initialize alert colors with the current theme
        updateAlertColors(with: currentTheme)
    }
    
    // Get all available themes
    var availableThemes: [ThemeProtocol] {
        let themes = Array(themes.values)
        
        return themes.sorted { $0.displayName < $1.displayName }
    }
    
    // Set theme by ID
    func setTheme(id: String) {
        if let theme = availableThemes.first(where: { $0.id == id }) {
            self.currentTheme = theme
            // explicitly tell the system the element has changed
            self.objectWillChange.send()
            UserDefaults.standard.set(theme.id, forKey: "selectedThemeId")
            updateAlertColors(with: theme)
        }
    }

    // Set theme by direct reference
    func setTheme(_ theme: ThemeProtocol) {
        currentTheme = theme
        UserDefaults.standard.set(theme.id, forKey: "selectedThemeId")
        updateAlertColors(with: theme)
    }
    
    // Update alert colors with the current theme
    private func updateAlertColors(with theme: ThemeProtocol) {
        // Set alert button colors to match theme accent color
        UIApplication.setAlertButtonsColor(to: UIColor(theme.accent))
    }

    // Helper property for views that need to set ColorScheme
    var colorScheme: ColorScheme? {
        return currentTheme.preferredColorScheme
    }
}
