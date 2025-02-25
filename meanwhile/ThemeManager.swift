//
//  ThemeManager.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

// ThemeManager.swift
import SwiftUI
import Combine // handler for asychronous events within SwiftUI

enum AppTheme: Int { // custom data type that allows for grouping related values
    case system = 0
    case light = 1
    case dark = 2
}

class ThemeManager: ObservableObject {
    @Published var currentTheme: AppTheme
    
    init() {
        let savedTheme = UserDefaults.standard.integer(forKey: "selectedTheme")
        currentTheme = AppTheme(rawValue: savedTheme) ?? .system
    }
    
    func setTheme(_ theme: AppTheme) {
        currentTheme = theme
        UserDefaults.standard.set(theme.rawValue, forKey: "selectedTheme")
    }
    
    var colorScheme: ColorScheme? {
        switch currentTheme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
