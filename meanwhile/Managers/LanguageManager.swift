import Foundation
import SwiftUI
import Combine

class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    
    @Published var currentLanguage: Language = .english {
        didSet {
            if currentLanguage != oldValue {
                saveLanguagePreference()
                updateLocalizationBundle()
                NotificationCenter.default.post(name: Notification.Name("LanguageChanged"), object: nil)
            }
        }
    }
    
    // Add a property to trigger UI refresh
    @Published var refreshRequired: Bool = false
    
    // Method to trigger a complete UI refresh
    func triggerAppRefresh() {
        // We'll use this to rebuild the view hierarchy
        self.refreshRequired.toggle()
        
        // Post notification for views that need to handle special refresh
        NotificationCenter.default.post(name: Notification.Name("AppNeedsFullRefresh"), object: nil)
    }
    
    enum Language: String, CaseIterable, Identifiable {
        case english = "en"
        case japanese = "ja"
        
        var id: String { self.rawValue }
        
        var displayName: String {
            switch self {
            case .english:
                return "English"
            case .japanese:
                return "Japanese"
            }
        }
        
        var localizedName: String {
            switch self {
            case .english:
                return "English".localized
            case .japanese:
                return "Japanese".localized
            }
        }
    }
    
    private init() {
        if let savedLanguage = UserDefaults.standard.string(forKey: "selectedLanguage"),
           let language = Language(rawValue: savedLanguage) {
            self.currentLanguage = language
        } else {
            // Default to system language if possible, or fall back to English
            let preferredLanguage = Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "en"
            if preferredLanguage == "ja" {
                self.currentLanguage = .japanese
            } else {
                self.currentLanguage = .english
            }
        }
        
        updateLocalizationBundle()
    }
    
    private func saveLanguagePreference() {
        UserDefaults.standard.set(currentLanguage.rawValue, forKey: "selectedLanguage")
    }
    
    private func updateLocalizationBundle() {
        Bundle.setLanguage(currentLanguage.rawValue)
    }
    
    func setLanguage(_ language: Language) {
        if currentLanguage != language {
            currentLanguage = language
            triggerAppRefresh()
        }
    }
} 