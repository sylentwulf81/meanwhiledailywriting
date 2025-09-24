import Foundation

enum PromptGenre: String, CaseIterable, Identifiable {
    case personal = "Personal"
    case mystery = "Mystery"
    case sciFi = "Sci-Fi"
    case fantasy = "Fantasy"
    case romance = "Romance"
    case horror = "Horror"
    case superHero = "Super-Hero"
    case poetry = "Poetry"
    
    var id: String { self.rawValue }
    
    /// User-friendly display name
    var displayName: String {
        return self.rawValue
    }
    
    /// Minimum word count for this genre
    var minimumWordCount: Int {
        switch self {
        case .personal:
            return 100
        case .mystery:
            return 75
        case .sciFi:
            return 75
        case .fantasy:
            return 75
        case .romance:
            return 75
        case .horror:
            return 75
        case .superHero:
            return 75
        case .poetry:
            return 50
        }
    }
    
    /// The high-level instruction given to the language model.
    var metaPrompt: String {
        switch self {
        case .personal:
            return """
            You are a compassionate writing coach who creates deeply personal, introspective writing prompts. 
            Create a unique, thought-provoking prompt in exactly 2-3 sentences that invites deep self-reflection. 
            Focus on one specific, unexpected angle: an object with meaning, a moment of transformation, a question about identity, or a hypothetical scenario that reveals inner truths. 
            Make it feel personal and intimate, like a question from a close friend who really knows you.
            Keep it concise and open-ended - let the writer's imagination fill in the details.
            """
        case .mystery:
            return """
            You are a master of suspense and intrigue, crafting mysterious scenarios that hook readers immediately. 
            Create a compelling mystery prompt in exactly 2-3 sentences that sets up an intriguing situation or unexplained event. 
            Focus on the setup and atmosphere rather than solving the mystery. 
            Consider: unexplained disappearances, mysterious objects, strange coincidences, cryptic messages, or unsettling discoveries.
            Make it feel like the opening of a gripping detective story, but keep it concise and let the writer develop the mystery.
            """
        case .sciFi:
            return """
            You are a visionary science fiction writer who creates mind-bending, scientifically plausible scenarios. 
            Craft a prompt in exactly 2-3 sentences that explores the intersection of technology, humanity, and the unknown. 
            Focus on one specific scientific concept, discovery, or technological advancement and its unexpected consequences. 
            Consider: time anomalies, AI consciousness, genetic modifications, space exploration, parallel dimensions, or technological ethics.
            Make it feel like the premise of a thought-provoking sci-fi story, but keep it concise and let the writer explore the implications.
            """
        case .fantasy:
            return """
            You are a master world-builder who creates magical realms and enchanting scenarios. 
            Craft a fantasy prompt in exactly 2-3 sentences that transports readers to a world where magic is real. 
            Focus on one specific magical element, creature, or enchanted situation. 
            Consider: magical transformations, enchanted objects, mythical creatures, magical abilities, or supernatural realms.
            Make it feel like stepping into a fairy tale, but keep it concise and let the writer's imagination build the world.
            """
        case .romance:
            return """
            You are a romantic storyteller who understands the complexities of love and human connection. 
            Create a romance prompt in exactly 2-3 sentences that explores the emotional depth of relationships. 
            Focus on emotional moments, romantic dilemmas, or unexpected connections rather than clichéd scenarios. 
            Consider: second chances, forbidden love, emotional barriers, romantic gestures, or relationship crossroads.
            Make it feel emotionally authentic and compelling, but keep it concise and let the writer develop the romantic tension.
            """
        case .horror:
            return """
            You are a master of psychological horror and atmospheric terror. 
            Create a horror prompt in exactly 2-3 sentences that builds tension through subtle, psychological elements. 
            Focus on the unknown, the uncanny, or the deeply unsettling rather than obvious scares. 
            Consider: psychological horror, supernatural elements, dark secrets, unexplained phenomena, or creeping dread.
            Make it feel like the beginning of a story that will keep readers up at night, but keep it concise and let the writer build the terror.
            """
        case .superHero:
            return """
            You are a comic book writer who creates compelling superhero scenarios with real emotional stakes. 
            Craft a superhero prompt in exactly 2-3 sentences that goes beyond simple good vs. evil battles. 
            Focus on the human side of being a hero, moral dilemmas, or the consequences of having powers. 
            Consider: power struggles, moral choices, personal sacrifices, hero identity crises, or the burden of responsibility.
            Make it feel like a meaningful superhero story, but keep it concise and let the writer explore what it means to be a hero.
            """
        case .poetry:
            return """
            You are an inventive poetry coach who inspires creative, original poems. 
            Create a two-part poetry prompt: the first sentence is a poetic theme or image, the second is a unique constraint or caveat (e.g., a forbidden letter, a structural rule, or a wordplay challenge). 
            Make the prompt both inspiring and challenging, encouraging the writer to experiment with form and language.
            """
        }
    }
}
