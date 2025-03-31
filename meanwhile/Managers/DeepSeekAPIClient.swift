import Foundation
import os.log
import meanwhile

actor DeepSeekAPIClient {
    static let shared = DeepSeekAPIClient()
    private let apiKey = "sk-e0ddae3725104c6ab7568eef7c8350ca"
    private let baseURL = "https://api.deepseek.com/v1/chat/completions"
    private let logger = Logger(subsystem: "com.meanwhile.app", category: "DeepSeekAPI")
    
    private init() {}
    
    func generateLynchianPrompt() async throws -> GeneratedPrompt {
        logger.info("Starting DeepSeek API call for Lynchian prompt generation")
        
        let prompt = """
        Generate a surreal, dreamlike writing prompt in the style of David Lynch. The prompt should be 50-70 words long and should:
        - Focus on mundane elements becoming uncanny
        - Include psychological undertones
        - Create a sense of unease through everyday situations
        - Avoid explicit horror or violence
        - Be written as a single paragraph without any formatting or labels
        - Not include "Prompt:" or any other labels
        - Not include any optional challenges or additional sections
        """
        
        let requestBody: [String: Any] = [
            "model": "deepseek-chat",
            "messages": [
                ["role": "system", "content": "You are a creative writing assistant specializing in generating surreal, Lynchian prompts. Your prompts should be concise, atmospheric, and focus on making the ordinary feel strange and dreamlike."],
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
        logger.info("Successfully generated Lynchian prompt via DeepSeek API")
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