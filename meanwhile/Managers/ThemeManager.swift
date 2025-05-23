import SwiftUI
import Combine
// Remove UIKit import as we are removing direct UIKit manipulation
// import UIKit

public class ThemeManager: ObservableObject {
    // Shared instance for app-wide use
    public static let shared = ThemeManager()
    
    // Dictionary of available themes
    private var themes: [String: ThemeProtocol] = [:]
    
    // Currently selected theme
    @Published public private(set) var currentTheme: ThemeProtocol
    @AppStorage("selectedThemeId") private var selectedThemeId: String = "system" // Default to system
    
    // Preview mode properties
    @Published public private(set) var isPreviewMode: Bool = false
    @Published public private(set) var previewTheme: ThemeProtocol?
    
    public init() {
        // Register the simplified set of themes
        let systemTheme = SystemTheme()
        let meanwhileTheme = MeanwhileTheme()
        let lightTheme = LightTheme()
        let darkTheme = DarkTheme()
        let burbankTheme = BurbankTheme()
        let champernowneTheme = ChampernowneTheme()
        let popStarTheme = PopStarTheme()
        let thisIsTheGirlTheme = ThisIsTheGirlTheme()
        let goldenSunshineTheme = GoldenSunshineTheme()
        let inlandEmpireTheme = InlandEmpireTheme()
        let twinPeaksTheme = TwinPeaksTheme()
        let mulhollandTheme = MulhollandTheme()
        let pacificTheme = PacificTheme()
        
        themes[systemTheme.id] = systemTheme
        themes[meanwhileTheme.id] = meanwhileTheme
        themes[lightTheme.id] = lightTheme
        themes[darkTheme.id] = darkTheme
        themes[burbankTheme.id] = burbankTheme
        themes[champernowneTheme.id] = champernowneTheme
        themes[popStarTheme.id] = popStarTheme
        themes[thisIsTheGirlTheme.id] = thisIsTheGirlTheme
        themes[goldenSunshineTheme.id] = goldenSunshineTheme
        themes[inlandEmpireTheme.id] = inlandEmpireTheme
        themes[twinPeaksTheme.id] = twinPeaksTheme
        themes[mulhollandTheme.id] = mulhollandTheme
        themes[pacificTheme.id] = pacificTheme
        
        // Initialize currentTheme with a default
        self.currentTheme = systemTheme
        
        // Now that all stored properties are initialized, read the stored preference
        if let storedTheme = themes[selectedThemeId] {
            // If a valid theme ID was stored, set it as the current theme
            self.currentTheme = storedTheme
        } else {
            // If the stored ID is invalid (e.g., theme removed), default to system 
            // and update the stored ID to reflect the actual default.
            self.currentTheme = systemTheme
            self.selectedThemeId = systemTheme.id
        }
    }
    
    // Get all available themes
    public var availableThemes: [ThemeProtocol] {
        return Array(themes.values).sorted { $0.displayName < $1.displayName }
    }
    
    // Get the effective theme (now just returns current theme)
    public var effectiveTheme: ThemeProtocol {
        return currentTheme
    }
    
    // Apply theme directly (now public)
    public func applyTheme(_ theme: ThemeProtocol) {
        // Update the current theme
        self.currentTheme = theme
        
        // Persist the selection
        self.selectedThemeId = theme.id
    }

    // Helper property for views that need to set ColorScheme
    public var colorScheme: ColorScheme? {
        return currentTheme.preferredColorScheme
    }
    
    // Remove all complex UIKit appearance methods
    // private func updateAlertColors(with theme: ThemeProtocol) { ... }
    // private func applyThemeTemporarily(_ theme: ThemeProtocol) { ... }
    // private func applyTheme(_ theme: ThemeProtocol) { ... } // Replaced with simpler version
    // private func forceAppearanceUpdate() { ... }
    // private func updateTabBarDirectly(_ viewController: UIViewController?) { ... }
    // private func updateAppearanceForView(_ viewController: UIViewController?) { ... }
}

// Remove ThemeError enum if not used elsewhere, or keep if needed
// enum ThemeError: Error {
//    case premiumRequired
// } 
