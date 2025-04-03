//
//  ThemeProtocol.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 3/2/25.
//

import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// Define the theme protocol
public protocol ThemeProtocol {
    // Basic properties
    var id: String { get }
    var displayName: String { get }
    
    // Colors
    var background: Color { get }
    var elementBackground: Color { get }  
    var text: Color { get }
    var accent: Color { get }
    var title: Color { get }
    var subtitle: Color { get }
    var bullet: Color { get }
    var bodytext: Color { get }
    var button: Color { get }
    var buttonelement: Color { get }
    var callout: Color { get }
    // system integration
    var preferredColorScheme: ColorScheme? { get }
}

// System default theme
public struct SystemTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "system"
    public var displayName: String = "System Default"
    
    // Colors
    public var background: Color = Color(.systemBackground)
    public var elementBackground: Color = Color(.secondarySystemBackground)
    public var text: Color = Color.primary
    public var accent: Color = Color.blue
    public var title: Color = Color.primary
    public var subtitle: Color = Color.secondary
    public var bullet: Color = Color.gray
    public var bodytext: Color = Color.primary
    public var button: Color = Color.blue
    public var buttonelement: Color = Color.gray
    public var callout: Color = Color.secondary
    
    // System integration
    public var preferredColorScheme: ColorScheme? = nil
}

// Light theme
public struct LightTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "light"
    public var displayName: String = "Light"
    
    // Colors
    public var background: Color = Color.white
    public var elementBackground: Color = Color(hex: "F5F5F5")  // Light gray for elements
    public var text: Color = Color.black
    public var accent: Color = Color.blue
    public var title: Color = Color.black
    public var subtitle: Color = Color.gray
    public var bullet: Color = Color.gray
    public var bodytext: Color = Color.black
    public var button: Color = Color.blue
    public var buttonelement: Color = Color.gray
    public var callout: Color = Color.gray
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .light
}

// Dark theme
public struct DarkTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "dark"
    public var displayName: String = "Dark"
    
    // Colors
    public var background: Color = Color.black
    public var elementBackground: Color = Color(hex: "1C1C1E")
    public var text: Color = Color.white
    public var accent: Color = Color.blue
    public var title: Color = Color.white
    public var subtitle: Color = Color.white
    public var bullet: Color = Color.gray
    public var bodytext: Color = Color.white
    public var button: Color = Color.blue
    public var buttonelement: Color = Color.gray
    public var callout: Color = Color.gray
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .dark
}

// Golden Sunshine theme
public struct GoldenSunshineTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "golden_sunshine"
    public var displayName: String = "Golden Sunshine"
    
    // Colors
    public var background: Color = Color(hex: "#FFF8E7")
    public var elementBackground: Color = Color(hex: "#FFF1D6")
    public var text: Color = Color(hex: "#4A4A4A")
    public var accent: Color = Color(hex: "#FFB347")
    public var title: Color = Color(hex: "#333333")
    public var subtitle: Color = Color(hex: "#666666")
    public var bullet: Color = Color(hex: "#FFB347")
    public var bodytext: Color = Color(hex: "#4A4A4A")
    public var button: Color = Color(hex: "#FFB347")
    public var buttonelement: Color = Color(hex: "#FFFFFF")
    public var callout: Color = Color(hex: "#FFF1D6")
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .light
}

// Inland Empire theme
public struct InlandEmpireTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "inland_empire"
    public var displayName: String = "Inland Empire"
    
    // Colors
    public var background: Color = Color(hex: "#2C3E50")
    public var elementBackground: Color = Color(hex: "#34495E")
    public var text: Color = Color(hex: "#ECF0F1")
    public var accent: Color = Color(hex: "#E74C3C")
    public var title: Color = Color(hex: "#FFFFFF")
    public var subtitle: Color = Color(hex: "#BDC3C7")
    public var bullet: Color = Color(hex: "#E74C3C")
    public var bodytext: Color = Color(hex: "#ECF0F1")
    public var button: Color = Color(hex: "#E74C3C")
    public var buttonelement: Color = Color(hex: "#FFFFFF")
    public var callout: Color = Color(hex: "#34495E")
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .dark
}

// Burbank theme
public struct BurbankTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "burbank"
    public var displayName: String = "Burbank"
    
    // Colors - Reverted to 1.0.2 style (Dark Green/Red)
    public var background: Color = Color(hex: "#2F4F4F") // Dark Slate Gray/Green
    public var elementBackground: Color = Color(hex: "#3D6E70") // Slightly Lighter
    public var text: Color = Color(hex: "#FFFFFF")       // White
    public var accent: Color = Color(hex: "#8a2521")       // Updated Red
    public var title: Color = Color(hex: "#FFFFFF")       // White
    public var subtitle: Color = Color(hex: "#CCCCCC")       // Light Gray
    public var bullet: Color = Color(hex: "#8a2521")       // Updated Red
    public var bodytext: Color = Color(hex: "#FFFFFF")       // White
    public var button: Color = Color(hex: "#8a2521")       // Updated Red
    public var buttonelement: Color = Color(hex: "#FFFFFF")    // White
    public var callout: Color = Color(hex: "#3D6E70")    // Slightly Lighter
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .dark
}

// Champernowne theme
public struct ChampernowneTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "champernowne"
    public var displayName: String = "Champernowne"
    
    // Colors - Reverted to 1.0.2 style (Light Purple/Dark Purple)
    public var background: Color = Color(hex: "#E6E6FA") // Lavender
    public var elementBackground: Color = Color(hex: "#DCD0FF") // Lighter Purple
    public var text: Color = Color(hex: "#333333")       // Dark Gray
    public var accent: Color = Color(hex: "#8A2BE2")       // Blue Violet
    public var title: Color = Color(hex: "#333333")       // Dark Gray
    public var subtitle: Color = Color(hex: "#666666")       // Medium Gray
    public var bullet: Color = Color(hex: "#8A2BE2")       // Blue Violet
    public var bodytext: Color = Color(hex: "#333333")       // Dark Gray
    public var button: Color = Color(hex: "#8A2BE2")       // Blue Violet
    public var buttonelement: Color = Color(hex: "#FFFFFF")    // White
    public var callout: Color = Color(hex: "#DCD0FF") // Lighter Purple
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .light
}

// Pop Star - Hatsune Miku inspired theme
struct PopStarTheme: ThemeProtocol {
    var id: String = "popstar"
    var displayName: String = "Pop Star"
    
    // Colors
    var background: Color = Color(hex: "#0b0d0c")     // Miku's black
    var elementBackground: Color = Color(hex: "#131516")  // Slightly lighter variant of black
    var text: Color = Color(hex: "#f5f6f8")           // Light gray/white from palette
    var accent: Color = Color(hex: "#fe018f")         // Changed to pink for selected elements
    var title: Color = Color(hex: "#11c8d6")          // Kept teal for titles
    var subtitle: Color = Color(hex: "#11c8d6")       // Changed to teal for unselected nav elements
    var bullet: Color = Color(hex: "#fe018f")         // Kept Miku's hot pink for bullets/accents
    var bodytext: Color = Color(hex: "#f5f6f8")       // Light gray/white for body text
    var button: Color = Color(hex: "#11c8d6")         // Teal for buttons
    var buttonelement: Color = Color(hex: "#f5f6f8")  // Light gray/white for button text
    var callout: Color = Color(hex: "#171a1b")        // Changed to darker color for navigation bar background
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

// This Is The Girl - Pink and blonde theme
struct ThisIsTheGirlTheme: ThemeProtocol {
    var id: String = "thisisthegirl"
    var displayName: String = "This Is The Girl"
    
    // Colors
    var background: Color = Color(hex: "#F8EAD8")     // Soft blonde/cream background
    var elementBackground: Color = Color(hex: "#F0DFC9")  // Slightly darker cream for elements
    var text: Color = Color(hex: "#694D63")           // Deep mauve for text
    var accent: Color = Color(hex: "#FF5F85")         // Vibrant pink accent
    var title: Color = Color(hex: "#DF5277")          // Deeper pink for titles
    var subtitle: Color = Color(hex: "#A76B82")       // Muted rose for subtitles
    var bullet: Color = Color(hex: "#E99497")         // Soft coral for bullets
    var bodytext: Color = Color(hex: "#694D63")       // Deep mauve for body text
    var button: Color = Color(hex: "#FF5F85")         // Vibrant pink for buttons
    var buttonelement: Color = Color(hex: "#FFFFFF")  // White for button elements
    var callout: Color = Color(hex: "#B58E7F")        // Muted tan/brown for navigation bar background
    
    // System integration
    var preferredColorScheme: ColorScheme? = .light
}

// Meanwhile - Base theme inspired by the app's name
public struct MeanwhileTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "meanwhile"
    public var displayName: String = "Meanwhile"
    
    // Colors
    public var background: Color = Color(hex: "#1A1A1A")
    public var elementBackground: Color = Color(hex: "#242424")
    public var text: Color = Color(hex: "#E0E0E0")
    public var accent: Color = Color(hex: "#4A90E2")
    public var title: Color = Color(hex: "#FFFFFF")
    public var subtitle: Color = Color(hex: "#B0B0B0")
    public var bullet: Color = Color(hex: "#4A90E2")
    public var bodytext: Color = Color(hex: "#E0E0E0")
    public var button: Color = Color(hex: "#4A90E2")
    public var buttonelement: Color = Color(hex: "#FFFFFF")
    public var callout: Color = Color(hex: "#2D2D2D")
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .dark
}

// Twin Peaks - Lynch-inspired theme with red curtains and dark woods
struct TwinPeaksTheme: ThemeProtocol {
    var id: String = "twinpeaks"
    var displayName: String = "Twin Peaks"
    
    // Colors
    var background: Color = Color(hex: "#1C0F0F")     // Deep burgundy
    var elementBackground: Color = Color(hex: "#2A1A1A")  // Darker burgundy
    var text: Color = Color(hex: "#E6D5D5")           // Soft rose
    var accent: Color = Color(hex: "#D42F2F")         // Red curtains
    var title: Color = Color(hex: "#FFD700")          // Gold for titles
    var subtitle: Color = Color(hex: "#B8860B")       // Darker gold
    var bullet: Color = Color(hex: "#D42F2F")         // Red for bullets
    var bodytext: Color = Color(hex: "#E6D5D5")       // Soft rose for body text
    var button: Color = Color(hex: "#8B0000")         // Dark red for buttons
    var buttonelement: Color = Color(hex: "#FFD700")  // Gold for button text
    var callout: Color = Color(hex: "#2A1A1A")        // Darker burgundy for callouts
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

// Mulholland - Night drive theme
struct MulhollandTheme: ThemeProtocol {
    var id: String = "mulholland"
    var displayName: String = "Mulholland"
    
    // Colors
    var background: Color = Color(hex: "#2D2A4A")     // Deep midnight purple
    var elementBackground: Color = Color(hex: "#353152")  // Slightly lighter variant for elements
    var text: Color = Color(hex: "#F4F1FF")           // Soft lavender white
    var accent: Color = Color(hex: "#9C6DDE")         // Twilight violet
    var title: Color = Color(hex: "#A4D4B4")          // Mountain sage
    var subtitle: Color = Color(hex: "#96BAFF")       // Periwinkle blue
    var bullet: Color = Color(hex: "#FF7B9C")         // Warm rose
    var bodytext: Color = Color(hex: "#F4F1FF")       // Same as text for consistency
    var button: Color = Color(hex: "#6184D8")         // Hydrangea blue
    var buttonelement: Color = Color(hex: "#F4F1FF")  // Soft lavender white
    var callout: Color = Color(hex: "#383552")        // Darker bg variant for callouts/cards
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

// Pacific - Pacific Ocean inspired theme
struct PacificTheme: ThemeProtocol {
    var id: String = "pacific"
    var displayName: String = "Pacific"
    
    var background: Color = Color(hex: "#F0F7F9")     // Light blue-white background
    var elementBackground: Color = Color(hex: "#E5EEF2")  // Slightly darker blue-white for elements
    var text: Color = Color(hex: "#003E4C")           // Dark teal for better readability
    var accent: Color = Color(hex: "#FFB700")         // Kept the golden yellow accent
    var title: Color = Color(hex: "#002A35")          // Darker teal for titles
    var subtitle: Color = Color(hex: "#005A6B")       // Medium teal for subtitles
    var bullet: Color = Color(hex: "#005A6B")         // Medium teal for bullets
    var bodytext: Color = Color(hex: "#003E4C")       // Dark teal for body text
    var button: Color = Color(hex: "#005A6B")         // Medium teal for buttons
    var buttonelement: Color = Color(hex: "#FFFFFF")  // White for button text
    var callout: Color = Color(hex: "#D5E5EC")        // Light blue-gray for callouts
    
    // System integration
    var preferredColorScheme: ColorScheme? = .light
}


