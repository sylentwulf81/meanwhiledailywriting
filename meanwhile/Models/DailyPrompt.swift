import Foundation

enum PromptGenre: String, CaseIterable, Hashable, Codable {
    case basic = "Personal"
    case mystery = "Mystery"
    case sciFi = "Science Fiction"
    case fantasy = "Fantasy"
    case romance = "Romance"
    case horror = "Horror"
    case dreamy = "Dreamy"
    
    var promptContext: String {
        switch self {
        case .basic:
            return "Personal reflections often focus on meaningful experiences, emotions, relationships, and life lessons. They can include memories, daily observations, or significant moments that shaped personal growth."
        case .mystery:
            return "Mystery stories involve unexplained events, clues, investigations, and revelations. They often include elements of suspense, detective work, hidden secrets, and unexpected twists."
        case .sciFi:
            return "Science fiction explores future technologies, space exploration, artificial intelligence, alternate realities, and scientific advancement. It often examines how these elements impact society and human nature."
        case .fantasy:
            return "Fantasy writing incorporates magical elements, mythical creatures, supernatural powers, and imaginary worlds. It often includes quests, ancient prophecies, and the struggle between good and evil."
        case .romance:
            return "Romance stories focus on relationships, emotional connections, and personal chemistry between characters. They often include elements of attraction, conflict, personal growth, and the journey to finding love."
        case .horror:
            return "Horror writing creates atmosphere of fear, suspense, and dread. It often includes supernatural elements, psychological tension, unexplained phenomena, and situations that evoke primal fears."
        case .dreamy:
            return "Dreamy writing explores surreal, dreamlike scenarios that blur the line between reality and imagination. It often includes mundane elements that become uncanny, psychological undertones, and inexplicable events. Mood is key."
        }
    }
    
    // Returns true if this genre can use AI-generated prompts
    var canUseAI: Bool {
        // Currently only Dreamy genre uses AI generation
        return self == .dreamy
    }
    
    // Returns a symbol to display for this genre in the UI
    func getGenreSymbol(isConnected: Bool) -> (symbol: String, description: String)? {
        // Only show special indicators for genres that can use AI
        guard self.canUseAI else { return nil }
        
        if isConnected {
            // Online and AI-capable genre - show sparkle
            return ("✨", "AI-generated prompts available")
        } else {
            // Offline but AI-capable - show cloud slash
            return ("☁️ ✕", "Offline - using local prompts")
        }
    }
}

struct DailyPrompt: Identifiable, Codable, Hashable {
    let id: UUID
    let text: String
    let genre: PromptGenre
    let date: Date
    let isAIGenerated: Bool
    
    init(text: String, genre: PromptGenre, date: Date = Date(), isAIGenerated: Bool = false) {
        self.id = UUID()
        self.text = text
        self.genre = genre
        self.date = date
        self.isAIGenerated = isAIGenerated
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: DailyPrompt, rhs: DailyPrompt) -> Bool {
        lhs.id == rhs.id
    }
} 