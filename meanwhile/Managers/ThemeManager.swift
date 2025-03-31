import SwiftUI
import Combine
import UIKit

class ThemeManager: ObservableObject {
    // Shared instance for app-wide use
    static let shared = ThemeManager()
    
    // Dictionary of all available themes
    private var themes: [String: ThemeProtocol] = [:]
    
    // Currently selected theme
    @Published private(set) var currentTheme: ThemeProtocol
    
    // Premium themes
    private let premiumThemeIds = ["mulholland", "twinpeaks", "inlandempire", "popstar", "goldensunshine"]
    
    // Initialize with default themes
    init() {
        // Register all available themes
        let systemTheme = SystemTheme()
        let meanwhileTheme = MeanwhileTheme()
        let burbankTheme = BurbankTheme()
        let champernowneTheme = ChampernowneTheme()
        let popStarTheme = PopStarTheme()
        let thisIsTheGirlTheme = ThisIsTheGirlTheme()
        let goldenSunshineTheme = GoldenSunshineTheme()
        let inlandEmpireTheme = InlandEmpireTheme()
        let twinPeaksTheme = TwinPeaksTheme()
        let mulhollandTheme = MulhollandTheme()
        
        // Add themes to dictionary for lookup
        themes[systemTheme.id] = systemTheme
        themes[meanwhileTheme.id] = meanwhileTheme
        themes[burbankTheme.id] = burbankTheme
        themes[champernowneTheme.id] = champernowneTheme
        themes[popStarTheme.id] = popStarTheme
        themes[thisIsTheGirlTheme.id] = thisIsTheGirlTheme
        themes[goldenSunshineTheme.id] = goldenSunshineTheme
        themes[inlandEmpireTheme.id] = inlandEmpireTheme
        themes[twinPeaksTheme.id] = twinPeaksTheme
        themes[mulhollandTheme.id] = mulhollandTheme
        
        // Load saved theme or use default
        let savedThemeId = UserDefaults.standard.string(forKey: "selectedThemeId") ?? "meanwhile"
        currentTheme = themes[savedThemeId] ?? meanwhileTheme
        
        // Initialize alert colors with the current theme
        updateAlertColors(with: currentTheme)
    }
    
    // Get all available themes
    var availableThemes: [ThemeProtocol] {
        // Return all themes sorted by display name
        return Array(themes.values).sorted { $0.displayName < $1.displayName }
    }
    
    // Check if a theme is premium
    func isPremiumTheme(_ themeId: String) -> Bool {
        return premiumThemeIds.contains(themeId.lowercased())
    }
    
    // Set theme by ID
    func setTheme(id: String) async throws {
        if let theme = themes[id] {
            // Check if theme is premium
            if isPremiumTheme(id) {
                // Check subscription status
                if !(await StoreKitManager.shared.checkPremiumStatus()) {
                    throw ThemeError.premiumRequired
                }
            }
            
            // Ensure UI updates happen on the main thread
            await MainActor.run {
                self.currentTheme = theme
                // explicitly tell the system the element has changed
                self.objectWillChange.send()
                UserDefaults.standard.set(theme.id, forKey: "selectedThemeId")
                updateAlertColors(with: theme)
            }
        }
    }

    // Set theme by direct reference
    func setTheme(_ theme: ThemeProtocol) async throws {
        // Check if theme is premium
        if isPremiumTheme(theme.id) {
            // Check subscription status
            if !(await StoreKitManager.shared.checkPremiumStatus()) {
                throw ThemeError.premiumRequired
            }
        }
        
        // Ensure UI updates happen on the main thread
        await MainActor.run {
            self.currentTheme = theme
            UserDefaults.standard.set(theme.id, forKey: "selectedThemeId")
            updateAlertColors(with: theme)
        }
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

// Theme-related errors
enum ThemeError: Error {
    case premiumRequired
} 