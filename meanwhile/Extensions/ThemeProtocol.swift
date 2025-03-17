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
protocol ThemeProtocol {
    // Basic properties
    var id: String { get }
    var displayName: String { get }
    
    // Colors
    
    var background: Color { get }
    var elementBackground: Color { get }  // New property for interactive elements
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
struct SystemTheme: ThemeProtocol {
    var id: String = "system"
    var displayName: String = "System Default"
    
    // Colors
    var background: Color = Color(.systemBackground)
    var elementBackground: Color = Color(.secondarySystemBackground)
    var text: Color = Color.primary
    var accent: Color = Color.blue
    var title: Color = Color.primary
    var subtitle: Color = Color.secondary
    var bullet: Color = Color.gray
    var bodytext: Color = Color.primary
    var button: Color = Color.blue
    var buttonelement: Color = Color.gray
    var callout: Color = Color.secondary
    
    // System integration
    var preferredColorScheme: ColorScheme? = nil
}

// Light theme
struct LightTheme: ThemeProtocol {
    var id: String = "light"
    var displayName: String = "Light"
    
    // Colors
    
    var background: Color = Color.white
    var elementBackground: Color = Color(hex: "F5F5F5")  // Light gray for elements
    var text: Color = Color.black
    var accent: Color = Color.blue
    var title: Color = Color.black
    var subtitle: Color = Color.gray
    var bullet: Color = Color.gray
    var bodytext: Color = Color.black
    var button: Color = Color.blue
    var buttonelement: Color = Color.gray
    var callout: Color = Color.gray
    
    // System integration
    var preferredColorScheme: ColorScheme? = .light
}

// Dark theme
struct DarkTheme: ThemeProtocol {
    var id: String = "dark"
    var displayName: String = "Dark"
    
    // Colors
    var background: Color = Color.black
    var elementBackground: Color = Color(hex: "1C1C1E")  // Slightly lighter than black for elements
    var text: Color = Color.white
    var accent: Color = Color.blue
    var title: Color = Color.white
    var subtitle: Color = Color.white
    var bullet: Color = Color.gray
    var bodytext: Color = Color.white
    var button: Color = Color.blue
    var buttonelement: Color = Color.gray
    var callout: Color = Color.gray
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

// Golden Hour
struct GoldenHourTheme: ThemeProtocol {
    var id: String = "inlandempire"
    var displayName: String = "Inland Empire"
    
    // Colors
    var background: Color = Color(hex: "263238")  // Deep Coastal Cypress
    var elementBackground: Color = Color(hex: "2D3B41")  // Slightly lighter variant for elements
    var text: Color = Color(hex: "F6F1E9")        // Warm Parchment
    var accent: Color = Color(hex: "FF9E44")      // California Poppy
    var title: Color = Color(hex: "D7BE82")       // Golden Sand
    var subtitle: Color = Color(hex: "85B8CB")    // Malibu Sky Blue
    var bullet: Color = Color(hex: "EF7674")      // Sunset Pink
    var bodytext: Color = Color(hex: "F6F1E9")    // Same as text
    var button: Color = Color(hex: "5085A5")      // Pacific Ocean
    var buttonelement: Color = Color(hex: "F6F1E9") // Warm Parchment
    var callout: Color = Color(hex: "223735")     // Deeper variant of background
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

// Mulholland

struct MulhollandTheme: ThemeProtocol {
    var id: String = "mulholland"
    var displayName: String = "Mulholland"
    
    // Colors
    var background: Color = Color(hex: "2D2A4A")  // Deep Midnight Purple
    var elementBackground: Color = Color(hex: "353152")  // Slightly lighter variant for elements
    var text: Color = Color(hex: "F4F1FF")        // Soft Lavender White
    var accent: Color = Color(hex: "9C6DDE")      // Twilight Violet
    var title: Color = Color(hex: "A4D4B4")       // Mountain Sage
    var subtitle: Color = Color(hex: "96BAFF")    // Periwinkle Blue
    var bullet: Color = Color(hex: "FF7B9C")      // Warm Rose
    var bodytext: Color = Color(hex: "F4F1FF")    // Same as text for consistency
    var button: Color = Color(hex: "6184D8")      // Hydrangea Blue
    var buttonelement: Color = Color(hex: "F4F1FF") // Soft Lavender White
    var callout: Color = Color(hex: "383552")      // Darker bg variant for callouts/cards
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

struct InlandEmpireTheme: ThemeProtocol {
    var id: String = "goldenhour"
    var displayName: String = "Golden Hour"

    // Colors
    var background: Color = Color(hex: "#E2C9A1")     // Warm sand color
    var elementBackground: Color = Color(hex: "#D4BB8C")  // Slightly darker sand for elements
    var text: Color = Color(hex: "#5E3023")           // Rich brown for text (good contrast with sand)
    var accent: Color = Color(hex: "#C75F24")         // Burnt orange/terracotta for accent
    var title: Color = Color(hex: "#8B4513")          // Saddle brown for titles
    var subtitle: Color = Color(hex: "#6B4423")       // Darker brown for subtitles
    var bullet: Color = Color(hex: "#C75F24")         // Burnt orange for bullets
    var bodytext: Color = Color(hex: "#5E3023")       // Same rich brown for body text
    var button: Color = Color(hex: "#C75F24")         // Burnt orange for buttons
    var buttonelement: Color = Color(hex: "#F8F0E0")  // Light cream for button elements
    var callout: Color = Color(hex: "#7B4E2F")        // Darker brown for navigation bar background
    
    // System integration
    var preferredColorScheme: ColorScheme? = .light   // Changed to light to match desert brightness
}

// Burbank - Updated with new color palette
struct BurbankTheme: ThemeProtocol {
    var id: String = "burbank"
    var displayName: String = "Burbank"
    
    // Colors
    var background: Color = Color(hex: "0F2C25")     // Phthalo Green
    var elementBackground: Color = Color(hex: "153832")  // Slightly lighter Phthalo Green for elements
    var text: Color = Color(hex: "E9E9E9")           // Bright Gray for text
    var accent: Color = Color(hex: "D23939")         // Jasper red for accent (used for selected elements)
    var title: Color = Color(hex: "E9E9E9")          // Bright Gray for titles
    var subtitle: Color = Color(hex: "A6AB9F")       // Quick Silver for subtitles (unselected elements)
    var bullet: Color = Color(hex: "5A706C")         // Grey Green for bullets
    var bodytext: Color = Color(hex: "E9E9E9")       // Bright Gray for body text
    var button: Color = Color(hex: "D23939")         // Jasper red for buttons
    var buttonelement: Color = Color(hex: "E9E9E9")  // Bright Gray for button elements
    var callout: Color = Color(hex: "0B211C")        // Darker green for navigation bar background
    
    // System integration
    var preferredColorScheme: ColorScheme? = .dark
}

// Champernowne - Lavender & Purple Theme
struct ChampernowneTheme: ThemeProtocol {
    var id: String = "champernowne"
    var displayName: String = "Champernowne"
    
    // Colors
    var background: Color = Color(hex: "#F0E6FF")     // Light lavender background
    var elementBackground: Color = Color(hex: "#E2D4F5")  // Slightly darker lavender for elements
    var text: Color = Color(hex: "#3A265F")           // Dark purple for text (good contrast)
    var accent: Color = Color(hex: "#8A4FFF")         // Medium bright purple accent
    var title: Color = Color(hex: "#5D3E90")          // Rich purple for titles
    var subtitle: Color = Color(hex: "#7B6CA1")       // Muted purple for subtitles
    var bullet: Color = Color(hex: "#A76BFF")         // Brighter purple for bullets
    var bodytext: Color = Color(hex: "#3A265F")       // Same dark purple for body text
    var button: Color = Color(hex: "#8A4FFF")         // Medium purple for buttons
    var buttonelement: Color = Color(hex: "#FFFFFF")  // White for button text
    var callout: Color = Color(hex: "#4C3871")        // Darker purple for navigation bar background
    
    // System integration
    var preferredColorScheme: ColorScheme? = .light   // Light scheme for lavender background
}

// Pop Star - Miku-inspired teal/turquoise theme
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


