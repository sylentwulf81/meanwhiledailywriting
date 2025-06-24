import Foundation

enum PromptGenre: String, CaseIterable, Identifiable {
    case personal = "Personal"
    case mystery = "Mystery"
    case sciFi = "Sci-Fi"
    case fantasy = "Fantasy"
    case romance = "Romance"
    case horror = "Horror"
    case superHero = "Super-Hero"
    
    var id: String { self.rawValue }
    
    /// The high-level instruction given to the language model.
    var metaPrompt: String {
        switch self {
        case .personal:
            return "Generate a one sentence introspective writing prompt that encourages self-reflection about a personal memory, feeling, or a hypothetical personal question."
        case .mystery:
            return "Generate a short, two to three sentence writing prompt in the mystery genre. The prompt should suggest a mystery and give the writer a setup that will allow them to continue the story."
        case .sciFi:
            return "Generate a short writing prompt that encourages the user to write about a 'hard science fiction' concept or idea. The prompt should focus on a scientific discovery, alien world, or futuristic technology that factors into the story in some way."
        case .fantasy:
            return "Generate a short, two to three sentence magical writing prompt that invites the user to explore a magical world. It should be in the high fantasy genre and have one specific main idea."
        case .romance:
            return "Generate a short, emotionally engaging writing prompt in the romance genre. The prompt should focus on relationships, love, or a romantic dilemma."
        case .horror:
            return "Generate a short writing prompt that encourages the user to write a short horror story. The prompt should focus on a supernatural element, a dark secret, or a terrifying discovery."
        case .superHero:
            return "Generate a short, action-packed writing prompt in the superhero genre. The prompt should focus on a hero, their powers, and a challenge or villain they must face."
        }
    }
    
    /// A safe, static prompt to use if generation fails.
    var fallbackPrompt: String {
        switch self {
        case .personal:
            return "What is a small, happy memory you haven't thought about in a while?"
        case .mystery:
            return "The door was locked from the inside, but the room was empty. What happened?"
        case .sciFi:
            return "On the distant planet of Zorath, the people were all made of light, and communication was done through telepathy."
        case .fantasy:
            return "The kingdom of the dead was a real place, but it was a place of peace and tranquility, not fear."
        case .romance:
            return "Two strangers meet by chance and discover they share a secret past."
        case .horror:
            return "The dead walked the streets of the city, but they were not the ones you expected."
        case .superHero:
            return "A new hero discovers their powers on the day the city needs them most."
        }
    }
}
