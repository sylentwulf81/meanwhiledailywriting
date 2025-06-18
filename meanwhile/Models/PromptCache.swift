import Foundation

struct CachedPrompt: Codable {
    let prompt: String
    let timestamp: Date
    let usageCount: Int
    
    init(prompt: String, timestamp: Date = Date(), usageCount: Int = 0) {
        self.prompt = prompt
        self.timestamp = timestamp
        self.usageCount = usageCount
    }
}
