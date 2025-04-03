import SwiftUI
import Combine
import UIKit

public class ThemeManager: ObservableObject {
    // Shared instance for app-wide use
    public static let shared = ThemeManager()
    
    // Dictionary of all available themes
    private var themes: [String: ThemeProtocol] = [:]
    
    // Currently selected theme
    @Published public private(set) var currentTheme: ThemeProtocol
    @AppStorage("selectedThemeId") private var selectedThemeId: String = "default"
    
    /// Initialize with default themes
    /// - Note: This public initializer is provided for SwiftUI previews only.
    /// For production code, use `ThemeManager.shared` instead.
    public init() {
        // Create default theme first to initialize currentTheme
        let systemTheme = SystemTheme()
        self.currentTheme = systemTheme
        
        // Register all available themes
        let meanwhileTheme = MeanwhileTheme()
        let burbankTheme = BurbankTheme()
        let champernowneTheme = ChampernowneTheme()
        let popStarTheme = PopStarTheme()
        let thisIsTheGirlTheme = ThisIsTheGirlTheme()
        let goldenSunshineTheme = GoldenSunshineTheme()
        let inlandEmpireTheme = InlandEmpireTheme()
        let twinPeaksTheme = TwinPeaksTheme()
        let mulhollandTheme = MulhollandTheme()
        let pacificTheme = PacificTheme()
        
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
        themes[pacificTheme.id] = pacificTheme
        
        // Now that currentTheme is initialized, we can safely access selectedThemeId
        if let theme = themes[selectedThemeId] {
            self.currentTheme = theme
        }
        
        // Apply initial theme
        applyTheme(currentTheme)
    }
    
    // Get all available themes
    public var availableThemes: [ThemeProtocol] {
        // Return all themes sorted by display name
        return Array(themes.values).sorted { $0.displayName < $1.displayName }
    }
    
    // Set theme by ID
    public func setTheme(id: String) async throws {
        if let theme = themes[id] {
            // Ensure UI updates happen on the main thread
            await MainActor.run {
                self.currentTheme = theme
                self.selectedThemeId = theme.id
                // explicitly tell the system the element has changed
                self.objectWillChange.send()
                UserDefaults.standard.set(theme.id, forKey: "selectedThemeId")
                updateAlertColors(with: theme)
            }
            
            // Apply the theme
            applyTheme(theme)
        }
    }

    // Set theme by direct reference
    public func setTheme(_ theme: ThemeProtocol) async throws {
        // Ensure UI updates happen on the main thread
        await MainActor.run {
            withAnimation(.easeInOut(duration: 0.3)) {
                self.currentTheme = theme
                self.selectedThemeId = theme.id
            }
        }
        
        // Apply the theme
        applyTheme(theme)
    }
    
    // Update alert colors with the current theme
    private func updateAlertColors(with theme: ThemeProtocol) {
        // Set alert button colors to match theme accent color
        UIApplication.setAlertButtonsColor(to: UIColor(theme.accent))
    }

    // Helper property for views that need to set ColorScheme
    public var colorScheme: ColorScheme? {
        return currentTheme.preferredColorScheme
    }
    
    private func applyTheme(_ theme: ThemeProtocol) {
        // Apply theme to UI elements
        if #available(iOS 15.0, *) {
            let navigationBarAppearance = UINavigationBarAppearance()
            navigationBarAppearance.configureWithOpaqueBackground()
            navigationBarAppearance.backgroundColor = UIColor(theme.background)
            navigationBarAppearance.titleTextAttributes = [.foregroundColor: UIColor(theme.title)]
            navigationBarAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor(theme.title)]
            
            UINavigationBar.appearance().standardAppearance = navigationBarAppearance
            UINavigationBar.appearance().compactAppearance = navigationBarAppearance
            UINavigationBar.appearance().scrollEdgeAppearance = navigationBarAppearance
        }
        
        // Post notification for theme change
        NotificationCenter.default.post(name: Notification.Name("ThemeChanged"), object: nil)
    }
}

// Re-enable ThemeError enum
enum ThemeError: Error {
    case premiumRequired
} 
