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
        
        // **Fix:** Initialize currentTheme *before* accessing self.selectedThemeId
        self.currentTheme = systemTheme // Start with a default
        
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
        
        // No initial complex applyTheme call needed
    }
    
    // Get all available themes
    public var availableThemes: [ThemeProtocol] {
        return Array(themes.values).sorted { $0.displayName < $1.displayName }
    }
    
    // Get the effective theme (preview or current)
    public var effectiveTheme: ThemeProtocol {
        if isPreviewMode, let preview = previewTheme {
            return preview
        }
        return currentTheme
    }
    
    // Start previewing a theme by ID
    public func previewTheme(id: String) {
        guard let theme = themes[id] else { return }
        previewTheme(theme) // Call the other preview function
    }
    
    // Start previewing a theme by reference (Simplified)
    public func previewTheme(_ theme: ThemeProtocol) {
        // Don't do anything if this is already the previewed theme or the current theme
        if (isPreviewMode && previewTheme?.id == theme.id) || (!isPreviewMode && currentTheme.id == theme.id) {
            return
        }
        
        // Update preview state
        self.isPreviewMode = true
        self.previewTheme = theme
        
        // No explicit objectWillChange, UIKit updates, or notifications
    }
    
    // Cancel preview mode (Simplified)
    public func cancelPreview() {
        // Just reset the preview state
        self.isPreviewMode = false
        self.previewTheme = nil
        
        // No need to reapply current theme or force updates
    }
    
    // Apply the previewed theme permanently (Simplified)
    public func applyPreviewedTheme() {
        guard isPreviewMode, let themeToApply = previewTheme else { return }
        
        // Apply the theme
        applyTheme(themeToApply)
        
        // Exit preview mode
        self.isPreviewMode = false
        self.previewTheme = nil
        
        // No async/await needed, no complex setters, no notifications
    }
    
    // Set theme directly (Simplified internal method)
    private func applyTheme(_ theme: ThemeProtocol) {
        // Update the current theme
        self.currentTheme = theme
        
        // Persist the selection
        self.selectedThemeId = theme.id
        
        // No animations or complex setters needed here;
        // rely on @Published to update SwiftUI views.
    }

    // Helper property for views that need to set ColorScheme
    public var colorScheme: ColorScheme? {
        // Return the scheme of the *effective* theme (could be preview or current)
        return effectiveTheme.preferredColorScheme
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
