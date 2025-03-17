import Foundation

enum Config {
    // This is temporary - in production this should come from a secure backend
    static var openAIKey: String {
        return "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"
    }
    
    // TODO: Add in-app purchase identifier for AI prompts
    static let aiPromptsProductId = "com.meanwhile.aiPrompts"
} 