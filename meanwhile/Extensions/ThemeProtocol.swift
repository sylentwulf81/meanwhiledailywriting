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
    
    // Colors (Keep the properties, implementations will provide values)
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
    var shadow: Color { get }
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
    public var shadow: Color = Color.black.opacity(0.2)
    
    // System integration
    public var preferredColorScheme: ColorScheme? = nil
}

// Meanwhile - Base theme inspired by the app's name
public struct MeanwhileTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "meanwhile"
    public var displayName: String = "Meanwhile"
    
    // Colors
    public var background: Color = Color(hex: "#1A1A1A")
    public var elementBackground: Color = Color(hex: "#656565")
    public var text: Color = Color(hex: "#E0E0E0")
    public var accent: Color = Color(hex: "#4A90E2")
    public var title: Color = Color(hex: "#FFFFFF")
    public var subtitle: Color = Color(hex: "#B0B0B0")
    public var bullet: Color = Color(hex: "#4A90E2")
    public var bodytext: Color = Color(hex: "#E0E0E0")
    public var button: Color = Color(hex: "#4A90E2")
    public var buttonelement: Color = Color(hex: "#FFFFFF")
    public var callout: Color = Color(hex: "#2D2D2D")
    public var shadow: Color = Color.black.opacity(0.4)
    
    // System integration
    public var preferredColorScheme: ColorScheme? = .dark
}

// Base light theme
public struct LightTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "light"
    public var displayName: String = "Light"
    
    // Colors
    public var background: Color = Color.white
    public var elementBackground: Color = Color(hex: "F5F5F5")
    public var text: Color = Color.black
    public var accent: Color = Color.blue
    public var title: Color = Color.black
    public var subtitle: Color = Color.gray
    public var bullet: Color = Color.gray
    public var bodytext: Color = Color.black
    public var button: Color = Color.blue
    public var buttonelement: Color = Color.gray
    public var callout: Color = Color.gray
    public var shadow: Color = Color.gray.opacity(0.4)
    
    public var preferredColorScheme: ColorScheme? = .light
}

// Re-add Dark theme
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
    public var shadow: Color = Color.black.opacity(0.5)
    
    public var preferredColorScheme: ColorScheme? = .dark
}

// Re-add Golden Sunshine theme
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
    public var shadow: Color = Color(hex: "#4A4A4A").opacity(0.3)
    
    public var preferredColorScheme: ColorScheme? = .light
}

// Re-add Inland Empire theme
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
    public var shadow: Color = Color.black.opacity(0.5) 
    
    public var preferredColorScheme: ColorScheme? = .dark
}

// Re-add Burbank theme
public struct BurbankTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "burbank"
    public var displayName: String = "Burbank"
    
    public var background: Color = Color(hex: "#2F4F4F") 
    public var elementBackground: Color = Color(hex: "#3D6E70")
    public var text: Color = Color(hex: "#FFFFFF")
    public var accent: Color = Color(hex: "#8a2521")
    public var title: Color = Color(hex: "#FFFFFF")
    public var subtitle: Color = Color(hex: "#CCCCCC")
    public var bullet: Color = Color(hex: "#8a2521")
    public var bodytext: Color = Color(hex: "#FFFFFF")
    public var button: Color = Color(hex: "#8a2521")
    public var buttonelement: Color = Color(hex: "#FFFFFF")
    public var callout: Color = Color(hex: "#3D6E70")
    public var shadow: Color = Color.black.opacity(0.5)
    
    public var preferredColorScheme: ColorScheme? = .dark
}

// Re-add Champernowne theme
public struct ChampernowneTheme: ThemeProtocol {
    public init() {}
    
    public var id: String = "champernowne"
    public var displayName: String = "Champernowne"
    
    public var background: Color = Color(hex: "#E6E6FA")
    public var elementBackground: Color = Color(hex: "#DCD0FF")
    public var text: Color = Color(hex: "#333333")
    public var accent: Color = Color(hex: "#8A2BE2")
    public var title: Color = Color(hex: "#333333")
    public var subtitle: Color = Color(hex: "#666666")
    public var bullet: Color = Color(hex: "#8A2BE2")
    public var bodytext: Color = Color(hex: "#333333")
    public var button: Color = Color(hex: "#8A2BE2")
    public var buttonelement: Color = Color(hex: "#FFFFFF")
    public var callout: Color = Color(hex: "#DCD0FF")
    public var shadow: Color = Color.gray.opacity(0.5)
    
    public var preferredColorScheme: ColorScheme? = .light
}

// Re-add Pop Star theme
struct PopStarTheme: ThemeProtocol {
    var id: String = "popstar"
    var displayName: String = "Pop Star"
    
    var background: Color = Color(hex: "#0b0d0c")
    var elementBackground: Color = Color(hex: "#131516")
    var text: Color = Color(hex: "#f5f6f8")
    var accent: Color = Color(hex: "#fe018f")
    var title: Color = Color(hex: "#11c8d6")
    var subtitle: Color = Color(hex: "#11c8d6")
    var bullet: Color = Color(hex: "#fe018f")
    var bodytext: Color = Color(hex: "#f5f6f8")
    var button: Color = Color(hex: "#11c8d6")
    var buttonelement: Color = Color(hex: "#f5f6f8")
    var callout: Color = Color(hex: "#171a1b")
    var shadow: Color = Color.black.opacity(0.4)
    
    var preferredColorScheme: ColorScheme? = .dark
}

// Re-add This Is The Girl theme
struct ThisIsTheGirlTheme: ThemeProtocol {
    var id: String = "thisisthegirl"
    var displayName: String = "This Is The Girl"
    
    var background: Color = Color(hex: "#F8EAD8")
    var elementBackground: Color = Color(hex: "#F0DFC9")
    var text: Color = Color(hex: "#694D63")
    var accent: Color = Color(hex: "#FF5F85")
    var title: Color = Color(hex: "#DF5277")
    var subtitle: Color = Color(hex: "#A76B82")
    var bullet: Color = Color(hex: "#E99497")
    var bodytext: Color = Color(hex: "#694D63")
    var button: Color = Color(hex: "#FF5F85")
    var buttonelement: Color = Color(hex: "#FFFFFF")
    var callout: Color = Color(hex: "#B58E7F")
    var shadow: Color = Color.black.opacity(0.5)
    
    var preferredColorScheme: ColorScheme? = .light
}

// Re-add Twin Peaks theme
struct TwinPeaksTheme: ThemeProtocol {
    var id: String = "twinpeaks"
    var displayName: String = "Twin Peaks"
    
    var background: Color = Color(hex: "#1C0F0F")
    var elementBackground: Color = Color(hex: "#2A1A1A")
    var text: Color = Color(hex: "#E6D5D5")
    var accent: Color = Color(hex: "#D42F2F")
    var title: Color = Color(hex: "#FFD700")
    var subtitle: Color = Color(hex: "#B8860B")
    var bullet: Color = Color(hex: "#D42F2F")
    var bodytext: Color = Color(hex: "#E6D5D5")
    var button: Color = Color(hex: "#8B0000")
    var buttonelement: Color = Color(hex: "#FFD700")
    var callout: Color = Color(hex: "#2A1A1A")
    var shadow: Color = Color.black.opacity(0.5)
    
    var preferredColorScheme: ColorScheme? = .dark
}

// Re-add Mulholland theme
struct MulhollandTheme: ThemeProtocol {
    var id: String = "mulholland"
    var displayName: String = "Mulholland"
    
    var background: Color = Color(hex: "#2D2A4A")
    var elementBackground: Color = Color(hex: "#353152")
    var text: Color = Color(hex: "#F4F1FF")
    var accent: Color = Color(hex: "#9C6DDE")
    var title: Color = Color(hex: "#A4D4B4")
    var subtitle: Color = Color(hex: "#96BAFF")
    var bullet: Color = Color(hex: "#FF7B9C")
    var bodytext: Color = Color(hex: "#F4F1FF")
    var button: Color = Color(hex: "#6184D8")
    var buttonelement: Color = Color(hex: "#F4F1FF")
    var callout: Color = Color(hex: "#383552")
    var shadow: Color = Color.black.opacity(0.5)
    
    var preferredColorScheme: ColorScheme? = .dark
}

// Re-add Pacific theme
struct PacificTheme: ThemeProtocol {
    var id: String = "pacific"
    var displayName: String = "Pacific"
    
    var background: Color = Color(hex: "#F0F7F9")
    var elementBackground: Color = Color(hex: "#E5EEF2")
    var text: Color = Color(hex: "#003E4C")
    var accent: Color = Color(hex: "#FFB700")
    var title: Color = Color(hex: "#002A35")
    var subtitle: Color = Color(hex: "#005A6B")
    var bullet: Color = Color(hex: "#005A6B")
    var bodytext: Color = Color(hex: "#003E4C")
    var button: Color = Color(hex: "#005A6B")
    var buttonelement: Color = Color(hex: "#FFFFFF")
    var callout: Color = Color(hex: "#D5E5EC")
    var shadow: Color = Color.gray.opacity(0.4)
    
    var preferredColorScheme: ColorScheme? = .light
}

// Ensure UITabBarController extension remains removed/commented
/*
extension UITabBarController {
    // ... removed content ...
}
*/

// Re-add Forest theme
struct ForestTheme: ThemeProtocol {
    var id: String = "forest"
    var displayName: String = "Forest"
    
    var background: Color = Color(hex: "#1E2A23")
    var elementBackground: Color = Color(hex: "#283830")
    var text: Color = Color(hex: "#E8E8E8")
    var accent: Color = Color(hex: "#4CAF50")
    var title: Color = Color(hex: "#FFFFFF")
    var subtitle: Color = Color(hex: "#A0A0A0")
    var bullet: Color = Color(hex: "#4CAF50")
    var bodytext: Color = Color(hex: "#E8E8E8")
    var button: Color = Color(hex: "#4CAF50")
    var buttonelement: Color = Color(hex: "#FFFFFF")
    var callout: Color = Color(hex: "#283830")
    var shadow: Color = Color.black.opacity(0.5)
    
    var preferredColorScheme: ColorScheme? = .dark
}

// Re-add Ocean theme
struct OceanTheme: ThemeProtocol {
    var id: String = "ocean"
    var displayName: String = "Ocean"
    
    var background: Color = Color(hex: "#E0F7FA")
    var elementBackground: Color = Color(hex: "#B2EBF2")
    var text: Color = Color(hex: "#006064")
    var accent: Color = Color(hex: "#00ACC1")
    var title: Color = Color(hex: "#004D40")
    var subtitle: Color = Color(hex: "#00796B")
    var bullet: Color = Color(hex: "#00ACC1")
    var bodytext: Color = Color(hex: "#006064")
    var button: Color = Color(hex: "#00ACC1")
    var buttonelement: Color = Color(hex: "#FFFFFF")
    var callout: Color = Color(hex: "#B2EBF2")
    var shadow: Color = Color.gray.opacity(0.4)
    
    var preferredColorScheme: ColorScheme? = .light
}

// Blue Velvet theme
struct BlueVelvetTheme: ThemeProtocol {
    var id: String = "bluevelvet"
    var displayName: String = "Blue Velvet"
    
    var background: Color = Color(hex: "#0A0E1A")
    var elementBackground: Color = Color(hex: "#1A1F2E")
    var text: Color = Color(hex: "#E8F4FD")
    var accent: Color = Color(hex: "#4A90E2")
    var title: Color = Color(hex: "#7BB3F0")
    var subtitle: Color = Color(hex: "#9BC4F2")
    var bullet: Color = Color(hex: "#4A90E2")
    var bodytext: Color = Color(hex: "#E8F4FD")
    var button: Color = Color(hex: "#4A90E2")
    var buttonelement: Color = Color(hex: "#FFFFFF")
    var callout: Color = Color(hex: "#1A1F2E")
    var shadow: Color = Color.black.opacity(0.5)
    
    var preferredColorScheme: ColorScheme? = .dark
}


