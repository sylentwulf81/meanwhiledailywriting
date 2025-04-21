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
    
    // --- Genre-Specific Prompts ---

    // System prompts tailored for each genre
    private let genreSystemPrompts: [PromptGenre: [String]] = [
        .dreamy: [
            "You are a creative writing assistant specializing in generating surreal, dreamy writing prompts for creative fiction. Your prompts should be concise, atmospheric, and focus on making the ordinary feel strange and dreamlike.",
            "You are a writing prompt generator specializing in the unusual and surreal. Your prompts should evoke the feeling of a dream that's just on the edge of becoming a nightmare, without ever tipping over.",
            "You are a dream interpreter who creates writing prompts based on the strange logic of the unconscious mind. Your prompts should blend reality with the impossible in subtle, unsettling ways.",
            "You are an expert in surrealist fiction who creates writing prompts that blend everyday experiences with the uncanny and strange. Your prompts should leave the reader questioning what is real."
        ],
        .mystery: [
            "You are a creative writing assistant specializing in generating concise and intriguing mystery prompts focused on clues, secrets, and suspense.",
            "You are a mystery prompt generator. Create short prompts (50-70 words) that set up a puzzling situation or an unsolved crime, encouraging investigation.",
            "You are an expert in crafting atmospheric mystery scenarios. Generate prompts that hint at hidden motives and unexpected twists."
        ],
        .sciFi: [
            "You are a creative writing assistant specializing in generating thought-provoking science fiction prompts exploring future tech, space travel, or alien encounters.",
            "You are a sci-fi concept generator. Create short prompts (50-70 words) that introduce a unique technological advancement or a challenging futuristic scenario.",
            "You are an expert in speculative fiction. Generate prompts that question humanity's future or explore the vastness of the cosmos."
        ],
        .fantasy: [
            "You are a creative writing assistant specializing in generating imaginative fantasy prompts featuring magic, mythical creatures, and enchanted worlds.",
            "You are a fantasy world-builder. Create short prompts (50-70 words) that introduce a magical element or a quest in a fantastical setting.",
            "You are an expert in epic fantasy narratives. Generate prompts that hint at ancient prophecies, hidden powers, or looming conflicts."
        ],
        .romance: [
            "You are a creative writing assistant specializing in generating compelling romance prompts focusing on connection, relationships, and emotional journeys.",
            "You are a romance story starter generator. Create short prompts (50-70 words) depicting meet-cutes, relationship challenges, or declarations of love.",
            "You are an expert in crafting heartfelt romantic scenarios. Generate prompts that explore the complexities of love and attraction."
        ],
        .horror: [
            "You are a creative writing assistant specializing in generating suspenseful and unsettling horror prompts focusing on atmosphere, psychological tension, and the unknown.",
            "You are a horror scenario generator. Create short prompts (50-70 words) that build dread or introduce a subtle supernatural or terrifying element.",
            "You are an expert in crafting chilling narratives. Generate prompts that prey on common fears or twist the mundane into something sinister."
        ],
        .basic: [
            "You are a writing assistant who generates introspective and reflective personal writing prompts focusing on memories, emotions, and experiences.",
            "You are a personal reflection prompt generator. Create short prompts (50-70 words) encouraging users to explore their thoughts and feelings on a specific topic.",
            "You are an expert in guiding self-exploration through writing. Generate prompts that invite thoughtful consideration of personal history and growth."
        ]
    ]

    // User prompt templates providing instructions for each genre
    private let genreUserTemplates: [PromptGenre: [String]] = [
        .dreamy: [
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
        ],
        .mystery: [
            "Generate a concise (50-70 words) mystery prompt involving a hidden clue, a secret identity, or an unsolved crime in an atmospheric setting. Avoid clichés like amnesia. Single paragraph, no labels.",
            "Create a short mystery prompt (50-70 words) where a character stumbles upon a cryptic message or a puzzling object that hints at a larger conspiracy. Focus on intrigue. Single paragraph, no labels.",
            "Write a brief mystery scenario (50-70 words) featuring an unreliable narrator or conflicting accounts of an event. Imply that things are not as they seem. Single paragraph, no labels."
        ],
        .sciFi: [
            "Generate a concise (50-70 words) sci-fi prompt exploring the societal impact of a near-future technology (like advanced AI, genetic editing, or neural implants). Single paragraph, no labels.",
            "Create a short sci-fi prompt (50-70 words) about first contact with an alien intelligence that communicates in a completely unexpected way. Focus on the communication barrier. Single paragraph, no labels.",
            "Write a brief sci-fi scenario (50-70 words) set on a generation ship nearing its destination, where a startling discovery threatens the mission's purpose. Single paragraph, no labels."
        ],
        .fantasy: [
            "Generate a concise (50-70 words) fantasy prompt where a character discovers they possess a latent magical ability during a moment of crisis. Single paragraph, no labels.",
            "Create a short fantasy prompt (50-70 words) involving a journey to retrieve a lost artifact from an enchanted forest guarded by mythical creatures. Focus on the quest. Single paragraph, no labels.",
            "Write a brief fantasy scenario (50-70 words) set in a city powered by elemental magic, where the balance of power is suddenly disrupted. Single paragraph, no labels."
        ],
        .romance: [
            "Generate a concise (50-70 words) romance prompt about two characters with opposing goals who are forced to work together, leading to unexpected sparks. Focus on the 'enemies-to-lovers' dynamic. Single paragraph, no labels.",
            "Create a short romance prompt (50-70 words) where a character keeps running into the same intriguing stranger in serendipitous ways. Hint at fate or destiny. Single paragraph, no labels.",
            "Write a brief romance scenario (50-70 words) involving a heartfelt confession or a grand romantic gesture made at a significant location. Focus on vulnerability. Single paragraph, no labels."
        ],
        .horror: [
            "Generate a concise (50-70 words) horror prompt where a character finds an object (like a diary, tape, or photo) that reveals a disturbing truth about their home or family. Focus on unsettling discovery. Single paragraph, no labels.",
            "Create a short horror prompt (50-70 words) set in an isolated location (cabin, lighthouse, research station) where paranoia grows among the inhabitants due to strange occurrences. Focus on psychological tension. Single paragraph, no labels.",
            "Write a brief horror scenario (50-70 words) where a common childhood fear (the dark, clowns, dolls) manifests in a terrifyingly real way for an adult character. Avoid gore, focus on creepiness. Single paragraph, no labels."
        ],
        .basic: [
            "Generate a concise (50-70 words) personal reflection prompt asking the user to describe a moment they felt truly proud of themselves and why. Single paragraph, no labels.",
            "Create a short personal reflection prompt (50-70 words) asking the user to write a letter to their younger self offering advice or perspective. Single paragraph, no labels.",
            "Write a brief personal reflection prompt (50-70 words) asking the user to explore their relationship with a specific place that holds significant memories, good or bad. Single paragraph, no labels."
        ]
    ]

    // --- End Genre-Specific Prompts ---

    private init() {}
    
    func generateAIPrompt(for genre: PromptGenre) async throws -> GeneratedPrompt {
        // Check if we've reached the daily limit
        if await !limitManager.canGenerateAIPrompt() {
            logger.info("Daily AI prompt limit reached for genre \(genre.rawValue), falling back.")
            throw NSError(domain: "DeepSeekAPI", code: -2, userInfo: [NSLocalizedDescriptionKey: "Daily API limit reached"])
        }
        
        logger.info("Starting DeepSeek API call for \(genre.rawValue) prompt generation")
        
        // Select genre-specific system prompt and user prompt template
        guard let systemPromptsForGenre = genreSystemPrompts[genre],
              let userTemplatesForGenre = genreUserTemplates[genre],
              let systemPrompt = systemPromptsForGenre.randomElement(),
              let userPrompt = userTemplatesForGenre.randomElement() else {
            logger.error("Missing system prompts or user templates for genre: \(genre.rawValue)")
            throw NSError(domain: "DeepSeekAPI", code: -3, userInfo: [NSLocalizedDescriptionKey: "Missing prompt configuration for genre \(genre.rawValue)"])
        }
        
        let requestBody: [String: Any] = [
            "model": model, // Use the class property 'model'
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ],
            "temperature": 0.9,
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
        
        logger.info("Making API request to DeepSeek for genre \(genre.rawValue)")
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            logger.error("Invalid response type from DeepSeek API")
            throw URLError(.badServerResponse)
        }
        
        logger.info("Received response from DeepSeek API for genre \(genre.rawValue) with status code: \(httpResponse.statusCode)")
        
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
            logger.error("No prompt content in DeepSeek API response for genre \(genre.rawValue)")
            throw NSError(domain: "DeepSeekAPI", code: -1, userInfo: [NSLocalizedDescriptionKey: "No prompt generated for genre \(genre.rawValue)"])
        }
        
        // Process the prompt to ensure it's clean and meets requirements
        var trimmedPrompt = promptText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove any prompt: prefix or labels that might have been added
        if trimmedPrompt.lowercased().hasPrefix("prompt:") {
            let index = trimmedPrompt.index(trimmedPrompt.startIndex, offsetBy: 7)
            trimmedPrompt = String(trimmedPrompt[index...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        logger.info("Successfully generated \(genre.rawValue) prompt via DeepSeek API")
        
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
