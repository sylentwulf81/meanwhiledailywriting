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
    
    // Array of system prompts to enhance variety
    private let systemPrompts = [
        "You are a creative writing assistant specializing in generating surreal, dreamy writing prompts for creative fiction. Your prompts should be concise, atmospheric, and focus on making the ordinary feel strange and dreamlike.",
        "You are a writing prompt generator specializing in the unusual and surreal. Your prompts should evoke the feeling of a dream that's just on the edge of becoming a nightmare, without ever tipping over.",
        "You are a dream interpreter who creates writing prompts based on the strange logic of the unconscious mind. Your prompts should blend reality with the impossible in subtle, unsettling ways.",
        "You are an expert in surrealist fiction who creates writing prompts that blend everyday experiences with the uncanny and strange. Your prompts should leave the reader questioning what is real."
    ]
    
    // Array of user prompt templates to enhance variety
    private let promptTemplates = [
        """
        Please generate a surreal, dreamlike writing prompt in the style of David Lynch's films and writing. 
        The prompt should be 50-70 words long and should:
        - Focus on mundane elements becoming uncanny
        - Create a sense of unease from everyday situations
        - Avoid explicit horror, violence, gore, or explicit content
        - Be written as a single paragraph without any formatting or labels
        - Not include "Prompt:" or any other labels
        - Not include any optional challenges or additional sections
        - Be written in a way that encourages the user to write a creative story or continuation of the prompt
        - DO NOT use the names Linda, Laura, or Diane in your prompt
        - Include unusual locations like abandoned industrial areas, strange small towns, or liminal spaces
        """,
        
        """
        Create a surreal, dreamlike writing prompt that could inspire a Twin Peaks episode.
        The prompt should be 50-70 words long and must:
        - Transform ordinary objects or settings into something uncanny or mysterious
        - Create an atmosphere of underlying dread without explicit horror
        - Avoid using common character names (especially Linda, Laura, or Diane)
        - Include unusual imagery like strange animals, unexplained phenomena, or distorted perceptions
        - Be written as a single paragraph with no labels or formatting
        - Never include diners, cafes, or restaurants as the main setting
        """,
        
        """
        Write a surreal, dreamlike writing prompt that feels like it could be from a forgotten episode of The Twilight Zone.
        Requirements:
        - 50-70 words in a single paragraph
        - Focus on a seemingly normal situation that gradually reveals itself to be impossible or unsettling
        - Include strange temporal effects, déjà vu, or perception shifts
        - Avoid using the names Linda, Laura, or Diane
        - No explicit violence or horror
        - Do not use diners or cafes as settings
        - Include no labels, formatting, or additional instructions
        """
    ]
    
    private init() {}
    
    func generateDreamyPrompt() async throws -> GeneratedPrompt {
        // Check if we've reached the daily limit
        if await !limitManager.canGenerateAIPrompt() {
            logger.info("Daily AI prompt limit reached, falling back to local prompts")
            throw NSError(domain: "DeepSeekAPI", code: -2, userInfo: [NSLocalizedDescriptionKey: "Daily API limit reached"])
        }
        
        logger.info("Starting DeepSeek API call for Dreamy prompt generation")
        
        // Select random system prompt and user prompt for variety
        let systemPrompt = systemPrompts.randomElement() ?? systemPrompts[0]
        let userPrompt = promptTemplates.randomElement() ?? promptTemplates[0]
        
        let requestBody: [String: Any] = [
            "model": "deepseek-chat",
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ],
            "temperature": 0.9, // Increased for more variety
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
        
        // Process the prompt to ensure it's clean and meets requirements
        var trimmedPrompt = promptText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove any prompt: prefix or labels that might have been added
        if trimmedPrompt.lowercased().hasPrefix("prompt:") {
            let index = trimmedPrompt.index(trimmedPrompt.startIndex, offsetBy: 7)
            trimmedPrompt = String(trimmedPrompt[index...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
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
