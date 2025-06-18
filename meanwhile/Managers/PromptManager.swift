import Foundation
import SwiftUI
import os.log
#if canImport(FoundationModels)
import FoundationModels
#endif

struct PromptRecord: Codable {
    let text: String
    let date: Date
}

@MainActor
class PromptManager: ObservableObject {
    static let shared = PromptManager()
    private let calendar = Calendar.current
    private let userDefaults = UserDefaults.standard
    // The key now points to a dictionary of prompts.
    private let promptsKey = "storedGenrePrompts"
    
    @Published private(set) var isGenerating = false
    
    private var storedPrompts: [String: PromptRecord] = [:]

    private init() {
        loadStoredPrompts()
    }
    
    private func loadStoredPrompts() {
        if let data = userDefaults.data(forKey: promptsKey),
           let decoded = try? JSONDecoder().decode([String: PromptRecord].self, from: data) {
            storedPrompts = decoded
        }
    }
    
    private func saveStoredPrompts() {
        if let data = try? JSONEncoder().encode(storedPrompts) {
            userDefaults.set(data, forKey: promptsKey)
        }
    }
    
    private func hasValidPrompt(for genre: PromptGenre) -> Bool {
        guard let record = storedPrompts[genre.rawValue] else { return false }
        return calendar.isDateInToday(record.date)
    }
    
    // MARK: - Prompt Generation
    
    /// Ensures that a valid, non-expired prompt exists for every genre.
    /// This should be called once on app startup.
    func generateDailyPromptsIfNeeded() async {
        guard !isGenerating else { return }
        isGenerating = true
        var didGenerate: Bool = false

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let systemModel = SystemLanguageModel.default
            guard systemModel.isAvailable else {
                // Use fallback prompts when Foundation Models aren't available
                for genre in PromptGenre.allCases {
                    if !hasValidPrompt(for: genre) {
                        storedPrompts[genre.rawValue] = PromptRecord(text: genre.fallbackPrompt, date: Date())
                        didGenerate = true
                    }
                }
                if didGenerate { saveStoredPrompts() }
                isGenerating = false
                return
            }

            let session = LanguageModelSession()
            for genre in PromptGenre.allCases {
                if !hasValidPrompt(for: genre) {
                    do {
                        let stream = session.streamResponse(to: genre.metaPrompt)
                        var newPromptText = ""
                        for try await cumulativeText in stream {
                            newPromptText = cumulativeText
                        }
                        if !newPromptText.isEmpty {
                            storedPrompts[genre.rawValue] = PromptRecord(text: newPromptText, date: Date())
                            didGenerate = true
                        }
                    } catch {
                        storedPrompts[genre.rawValue] = PromptRecord(text: genre.fallbackPrompt, date: Date())
                        didGenerate = true
                    }
                }
            }
        } else {
            // Fallback implementation for iOS versions below 26.0
            for genre in PromptGenre.allCases {
                if !hasValidPrompt(for: genre) {
                    storedPrompts[genre.rawValue] = PromptRecord(text: genre.fallbackPrompt, date: Date())
                    didGenerate = true
                }
            }
        }
        #else
        // Fallback implementation when FoundationModels cannot be imported
        for genre in PromptGenre.allCases {
            if !hasValidPrompt(for: genre) {
                storedPrompts[genre.rawValue] = PromptRecord(text: genre.fallbackPrompt, date: Date())
                didGenerate = true
            }
        }
        #endif

        if didGenerate {
            saveStoredPrompts()
        }
        isGenerating = false
    }

    /// Retrieves the stored prompt for a given genre.
    func getPrompt(for genre: PromptGenre) -> String {
        if let record = storedPrompts[genre.rawValue], hasValidPrompt(for: genre) {
            return record.text
        }
        
        return genre.fallbackPrompt
    }

    // MARK: - Cache Maintenance
    
    func clearAllPrompts() {
        storedPrompts = [:]
        userDefaults.removeObject(forKey: promptsKey)
    }
} 
