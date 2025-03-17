import Foundation
import SwiftUI

@MainActor
class PromptManager: ObservableObject {
    static let shared = PromptManager()
    private let calendar = Calendar.current
    private let userDefaults = UserDefaults.standard
    private let promptsKey = "dailyPrompts"
    private let localGenerator = LocalPromptGenerator.shared
    
    @Published private(set) var currentPrompts: [PromptGenre: DailyPrompt] = [:]
    @Published private(set) var isGenerating = false
    private var lastUpdateDate: Date?
    
    private init() {
        self.isGenerating = false
        loadStoredPrompts()
    }
    
    func getPrompt(for genre: PromptGenre) async -> String {
        if shouldRefreshPrompts() {
            await refreshPrompts()
        }
        
        // Return cached prompt if available
        if let cachedPrompt = currentPrompts[genre] {
            return cachedPrompt.text
        }
        
        // Generate new prompt using local generator
        isGenerating = true
        let prompt = await localGenerator.generatePrompt(for: genre)
        isGenerating = false
        
        // Save the prompt 
        currentPrompts[genre] = DailyPrompt(text: prompt, genre: genre)
        savePrompts()
        return prompt
    }
    
    private func shouldRefreshPrompts() -> Bool {
        guard let lastUpdate = lastUpdateDate else { return true }
        return !Calendar.current.isDate(lastUpdate, inSameDayAs: Date())
    }
    
    private func refreshPrompts() async {
        currentPrompts.removeAll()
        lastUpdateDate = Date()
    }
    
    // For testing and preview purposes
    func clearPrompts() async {
        currentPrompts.removeAll()
        userDefaults.removeObject(forKey: promptsKey)
    }
    
    // Storage handling
    private func savePrompts() {
        if let encoded = try? JSONEncoder().encode(currentPrompts) {
            userDefaults.set(encoded, forKey: promptsKey)
        }
    }
    
    private func loadStoredPrompts() {
        if let data = userDefaults.data(forKey: promptsKey),
           let decoded = try? JSONDecoder().decode([PromptGenre: DailyPrompt].self, from: data) {
            currentPrompts = decoded
            lastUpdateDate = Date() // Set to today to avoid reset
        }
    }
} 