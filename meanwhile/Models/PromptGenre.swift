import Foundation

enum PromptGenre: String, CaseIterable, Identifiable {
    case personal = "Personal"
    case dreamy = "Dreamy"
    case gratitude = "Gratitude"
    case storyteller = "Storyteller"
    case mystery = "Mystery"
    case fantasy = "Fantasy"
    case horror = "Horror"
    case sciFi = "Sci-Fi"
    case historical = "Historical"
    case contemporary = "Contemporary"
    case experimental = "Experimental"
    
    var id: String { self.rawValue }
    
    /// The high-level instruction given to the language model.
    var metaPrompt: String {
        switch self {
        case .personal:
            return "Generate a short, two to three sentence introspective writing prompt that encourages self-reflection about a personal memory, feeling, or a hypothetical personal question."
        case .dreamy:
            return "Generate a short, surreal, and mysterious writing prompt in the style of magical realism or the films of David Lynch, the Weird Fiction genre, or the works of H.P. Lovecraft. It should be strange and evocative, hinting at a larger, unseen world and suggest a larger story."
        case .gratitude:
            return "Generate a short, gentle writing prompt that encourages the user to reflect on something they are grateful for, no matter how small."
        case .storyteller:
            return "Generate a classic, open-ended story starter in the form of a short writing prompt. It should begin with a compelling hook that invites a narrative continuation."
        case .mystery:
            return "Generate a short, two to three sentence writing prompt in the mystery genre. The prompt should suggest a mystery and give the writer a setup that will allow them to continue the story."
        case .fantasy:
            return "Generate a short, two to three sentence magical writing prompt that invites the user to explore a magical world. It should be in the high fantasy genre and have one specific main idea."
        case .horror:
            return "Generate a short writing prompt that encourages the user to write a short horror story. The prompt should focus on a supernatural element, a dark secret, or a terrifying discovery."
        case .sciFi:
            return "Generate a short writing prompt that encourages the user to write about a 'hard science fiction' concept or idea. The prompt should focus on a scientific discovery, alien world, or futuristic technology that factors into the story in some way."
        case .historical:
            return "Generate a short writing prompt that encourages the user to write about a notable historical event or figure. The prompt should focus on a specific time period and historical context."
        case .contemporary:
            return "Generate a short, contemporary writing prompt that invites the user to explore a contemporary world. The prompt should focus on modern life and contemporary issues, relationships between people, and mundane, ordinary life and drama."
        case .experimental:
            return "Generate a short writing prompt that invites the user to explore an experimental or avant-garde writing style."
        }
    }
    
    /// A safe, static prompt to use if generation fails.
    var fallbackPrompt: String {
        switch self {
        case .personal:
            return "What is a small, happy memory you haven't thought about in a while?"
        case .dreamy:
            return "The antique clock you found runs backward, but only on Tuesdays. What happens at the stroke of midnight?"
        case .gratitude:
            return "Describe a simple pleasure you experienced today."
        case .storyteller:
            return "The message arrived in a bottle, but it wasn't from the sea."
        case .mystery:
            return "The dame walked into the room and the door slammed shut behind her. She looked like 5 feet 11 inches of trouble."
        case .fantasy:
            return "The kingdom of the dead was a real place, but it was a place of peace and tranquility, not fear."
        case .horror:
            return "The dead walked the streets of the city, but they were not the ones you expected."
        case .sciFi:
            return "On the distant planet of Zorath, the people were all made of light, and communication was done through telepathy."
        case .historical:
            return "We didn't have to wonder what the world would be like if the Romans had won the war. We just had to live it."
        case .contemporary:
            return "The world is a dangerous place, but it's also a beautiful place, and I'm glad to be alive in it."
        case .experimental:
            return "She bebopped like jazz, waltzing, beautiful, knocked out loaded with a smile, and I, in love, couldn't get enough."
        }
    }
}
