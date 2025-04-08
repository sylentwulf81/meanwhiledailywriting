import Foundation
import os.log
import SwiftUI

// Manager to track and limit AI prompt resets for developers
@MainActor
class DeepSeekLimitManager: ObservableObject {
    static let shared = DeepSeekLimitManager()
    
    // Daily limit of 5 AI-generated prompts
    private let maxDailyResets = 5
    
    @AppStorage("aiPromptsUsedToday") private var aiPromptsUsedToday = 0
    @AppStorage("lastResetDate") private var lastResetDateString = ""
    @Published private(set) var remainingPrompts: Int = 5  // Initialize with max value
    
    private var lastResetDate: Date? {
        guard !lastResetDateString.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: lastResetDateString)
    }
    
    private init() {
        checkAndResetDailyCounter()  // This will set the correct remainingPrompts value
    }
    
    private func checkAndResetDailyCounter() {
        let today = Date()
        let calendar = Calendar.current
        
        if let lastDate = lastResetDate, !calendar.isDate(lastDate, inSameDayAs: today) {
            // Reset counter if it's a new day
            aiPromptsUsedToday = 0
            updateLastResetDate()
        } else if lastResetDate == nil {
            // First time initialization
            updateLastResetDate()
        }
        remainingPrompts = maxDailyResets - aiPromptsUsedToday
    }
    
    private func updateLastResetDate() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        lastResetDateString = formatter.string(from: Date())
    }
    
    func incrementPromptUsage() {
        Task { @MainActor in
            aiPromptsUsedToday += 1
            remainingPrompts = maxDailyResets - aiPromptsUsedToday
        }
    }
    
    func getRemainingResets() -> Int {
        checkAndResetDailyCounter()
        return max(0, maxDailyResets - aiPromptsUsedToday)
    }
    
    func canGenerateAIPrompt() -> Bool {
        checkAndResetDailyCounter()
        return aiPromptsUsedToday < maxDailyResets
    }
    
    func getUsageString() -> String {
        return "\(aiPromptsUsedToday) / \(maxDailyResets)"
    }
}

actor DeepSeekAPIClient {
    static let shared = DeepSeekAPIClient()
    private let apiKey = "sk-e0ddae3725104c6ab7568eef7c8350ca"
    private let baseURL = "https://api.deepseek.com/v1/chat/completions"
    private let logger = Logger(subsystem: "com.meanwhile.app", category: "DeepSeekAPI")
    private let limitManager = DeepSeekLimitManager.shared
    private let model = "deepseek-chat"
    
    private init() {}
    
    func generateDreamyPrompt() async throws -> GeneratedPrompt {
        // Check if we've reached the daily limit
        if await !limitManager.canGenerateAIPrompt() {
            logger.info("Daily AI prompt limit reached, falling back to local prompts")
            throw NSError(domain: "DeepSeekAPI", code: -2, userInfo: [NSLocalizedDescriptionKey: "Daily API limit reached"])
        }
        
        logger.info("Starting DeepSeek API call for Dreamy prompt generation")
        
        let prompt = """
        Please generate a surreal, dreamlike writing prompt in the style of David Lynch's films and writing. 
        The prompt should be 50-70 words long and should:
        - Focus on mundane elements becoming uncanny
        - Create a sense of unease from everyday situations
        - Avoid explicit horror, violence, gore, or explicit content
        - Be written as a single paragraph without any formatting or labels
        - Not include "Prompt:" or any other labels
        - Not include any optional challenges or additional sections
        - Be written in a way that encourages the user to write a creative story or continuation of the prompt
        - sometimes include dialogue
        """
        
        let requestBody: [String: Any] = [
            "model": "deepseek-chat",
            "messages": [
                ["role": "system", "content": "You are a creative writing assistant specializing in generating surreal, dreamy writing prompts for creative fiction. Your prompts should be concise, atmospheric, and focus on making the ordinary feel strange and dreamlike."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.8,
            "max_tokens": 150
        ]
        
        guard let url = URL(string: baseURL) else {
            logger.error("Failed to create URL for DeepSeek API")
            throw URLError(.badURL)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        logger.info("Making API request to DeepSeek")
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            logger.error("Invalid response type from DeepSeek API")
            throw URLError(.badServerResponse)
        }
        
        logger.info("Received response from DeepSeek API with status code: \(httpResponse.statusCode)")
        
        if httpResponse.statusCode != 200 {
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorJson["error"] as? [String: Any],
               let message = errorMessage["message"] as? String {
                logger.error("DeepSeek API error: \(message)")
            } else {
                logger.error("DeepSeek API error with status code: \(httpResponse.statusCode)")
            }
            throw URLError(.badServerResponse)
        }
        
        let decoder = JSONDecoder()
        let result = try decoder.decode(DeepSeekResponse.self, from: data)
        
        guard let promptText = result.choices.first?.message.content else {
            logger.error("No prompt content in DeepSeek API response")
            throw NSError(domain: "DeepSeekAPI", code: -1, userInfo: [NSLocalizedDescriptionKey: "No prompt generated"])
        }
        
        let trimmedPrompt = promptText.trimmingCharacters(in: .whitespacesAndNewlines)
        logger.info("Successfully generated Dreamy prompt via DeepSeek API")
        
        // Increment usage count for today after successful generation
        await limitManager.incrementPromptUsage()
        
        return GeneratedPrompt(text: trimmedPrompt, source: .ai)
    }
}

// Response models
struct DeepSeekResponse: Codable {
    let choices: [Choice]
}

struct Choice: Codable {
    let message: Message
}

struct Message: Codable {
    let content: String
} 
