import Foundation

struct CachedPrompt: Codable {
    let prompt: GeneratedPrompt
    let timestamp: Date
    let usageCount: Int
    
    init(prompt: GeneratedPrompt, timestamp: Date = Date(), usageCount: Int = 0) {
        self.prompt = prompt
        self.timestamp = timestamp
        self.usageCount = usageCount
    }
}

// Extension to make GeneratedPrompt codable
extension GeneratedPrompt: Codable {
    enum CodingKeys: String, CodingKey {
        case text
        case source
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        text = try container.decode(String.self, forKey: .text)
        source = try container.decode(PromptSource.self, forKey: .source)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(text, forKey: .text)
        try container.encode(source, forKey: .source)
    }
}

// Extension to make PromptSource codable
extension PromptSource: Codable {
    enum CodingKeys: String, CodingKey {
        case type
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "ai": self = .ai
        case "local": self = .local
        default: throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Invalid source type")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .ai: try container.encode("ai", forKey: .type)
        case .local: try container.encode("local", forKey: .type)
        }
    }
} 