import Foundation
import SwiftUI

@MainActor
class PromptManager: ObservableObject {
    static let shared = PromptManager()
    private let calendar = Calendar.current
    private let userDefaults = UserDefaults.standard
    private let promptsKey = "dailyPrompts"
    private let localGenerator = LocalPromptGenerator.shared
    private let cloudKitManager = CloudKitManager.shared
    private let limitManager = DeepSeekLimitManager.shared
    
    @Published private(set) var currentPrompts: [PromptGenre: DailyPrompt] = [:]
    @Published private(set) var isGenerating = false
    private var lastUpdateDate: Date?
    private var sharedPromptCache: [PromptGenre: [String]] = [:]
    private var isPreloading = false
    
    private init() {
        self.isGenerating = false
        loadStoredPrompts()
    }
    
    func getPrompt(for genre: PromptGenre) async -> String {
        // Return cached prompt if available and not expired
        if let cachedPrompt = currentPrompts[genre], !shouldRefreshPrompts() {
            return cachedPrompt.text
        }
        
        // Try to get a shared prompt from cache first
        if var cachedPrompts = sharedPromptCache[genre], !cachedPrompts.isEmpty {
            let prompt = cachedPrompts.removeFirst()
            sharedPromptCache[genre] = cachedPrompts
            // Increment usage count in background
            Task {
                try? await cloudKitManager.incrementPromptUsage(prompt)
            }
            return prompt
        }
        
        // Generate new prompt using local generator
        isGenerating = true
        let generatedPrompt = await localGenerator.generatePrompt(for: genre)
        isGenerating = false
        
        // Save the prompt
        currentPrompts[genre] = DailyPrompt(text: generatedPrompt.text, genre: genre)
        savePrompts()
        
        // Share the generated prompt in background
        Task {
            // Only share AI-generated prompts to reduce database clutter
            if generatedPrompt.source == .ai {
                try? await cloudKitManager.saveSharedPrompt(generatedPrompt.text, genre: genre)
            }
        }
        
        return generatedPrompt.text
    }
    
    func getPromptWithSource(for genre: PromptGenre) async throws -> (text: String, isAI: Bool) {
        // Return cached prompt if available and not expired
        if let cachedPrompt = currentPrompts[genre], !shouldRefreshPrompts() {
            return (cachedPrompt.text, cachedPrompt.isAIGenerated)
        }
        
        // Try to get a shared prompt from cache first
        if var cachedPrompts = sharedPromptCache[genre], !cachedPrompts.isEmpty {
            let prompt = cachedPrompts.removeFirst()
            sharedPromptCache[genre] = cachedPrompts
            // Increment usage count in background
            Task {
                try? await cloudKitManager.incrementPromptUsage(prompt)
            }
            return (prompt, false)
        }
        
        // Check AI limits for Dreamy prompts
        if genre == .dreamy {
            let canGenerateAI = limitManager.canGenerateAIPrompt()
            if !canGenerateAI {
                // If limit reached, use local fallback prompt
                if let fallbackPrompt = await localGenerator.generateLocalPromptFallback(for: genre) {
                    // Save the prompt
                    let dailyPrompt = DailyPrompt(
                        text: fallbackPrompt.text,
                        genre: genre,
                        isAIGenerated: false
                    )
                    currentPrompts[genre] = dailyPrompt
                    savePrompts()
                    
                    return (fallbackPrompt.text, false)
                }
            }
        }
        
        // Generate new prompt using local generator
        isGenerating = true
        let generatedPrompt = await localGenerator.generatePrompt(for: genre)
        isGenerating = false
        
        // Save the prompt
        let dailyPrompt = DailyPrompt(
            text: generatedPrompt.text,
            genre: genre,
            isAIGenerated: generatedPrompt.source == .ai
        )
        currentPrompts[genre] = dailyPrompt
        savePrompts()
        
        // Share the generated prompt in background
        Task {
            // Only share AI-generated prompts to reduce database clutter
            if generatedPrompt.source == .ai {
                try? await cloudKitManager.saveSharedPrompt(generatedPrompt.text, genre: genre)
            }
        }
        
        return (generatedPrompt.text, generatedPrompt.source == .ai)
    }
    
    private func getSharedPrompt(for genre: PromptGenre) async -> String? {
        // Check cache first
        if var cachedPrompts = sharedPromptCache[genre], !cachedPrompts.isEmpty {
            let prompt = cachedPrompts.removeFirst()
            sharedPromptCache[genre] = cachedPrompts
            // Increment usage count in background
            Task {
                try? await cloudKitManager.incrementPromptUsage(prompt)
            }
            return prompt
        }
        
        // Fetch new prompts from CloudKit
        do {
            let prompts = try await cloudKitManager.fetchSharedPrompts(for: genre)
            if !prompts.isEmpty {
                sharedPromptCache[genre] = Array(prompts.dropFirst())
                let prompt = prompts[0]
                // Increment usage count in background
                Task {
                    try? await cloudKitManager.incrementPromptUsage(prompt)
                }
                return prompt
            }
        } catch {
            print("Error fetching shared prompts: \(error)")
        }
        
        return nil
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
