import Foundation
import NaturalLanguage
import os.log

enum PromptSource {
    case ai
    case local
}

struct GeneratedPrompt {
    let text: String
    let source: PromptSource
}

actor LocalPromptGenerator {
    static let shared = LocalPromptGenerator()
    private let deepSeekClient = DeepSeekAPIClient.shared
    private let logger = Logger(subsystem: "com.meanwhile.app", category: "LocalPromptGenerator")
    private let limitManager = DeepSeekLimitManager.shared
    
    // Track which Dreamy prompts have been used
    private var unusedDreamyPrompts: [String] = []
    private var cachedAIPrompt: GeneratedPrompt?
    private var lastAIPromptDate: Date?
    
    // Dreamy prompts migrated from promptArray
    private let dreamyPrompts: [String] = [
        "Her morning coffee tastes oddly like burnt engine oil. When she pours it out, she hears distant mechanical whirring from deep within the sink drain.",
        "Every night at 3:33 AM, the hallway light flickers and someone whistles a tune she almost recognizes, but can't quite place.",
        "His reflection has started wearing different clothes than him. Today, it showed up in a red velvet suit from the 1950s. Whenever he looks at it directly, their eyes don't quite meet.",
        "She finds a small, yellowed envelope tucked away in her grandmother's attic. Inside, she discovers a single, yellowed piece of paper with a single word written on it: 'Run.'",
        "Every time she closes her eyes, she sees a different room. In one room, she's sitting on a park bench, sipping a cup of coffee. In another room, she's standing in a dark, empty hallway.",
        "In your basement, you find a radio that seems to only play random conversations from 30 years in the future. You've made a little money betting on sports and playing the market, always being careful not to attract too much attention. Today, they're discussing your disappearance.",
        "You discover that your shadow has been collecting other people's memories. It wants to trade them for something you're not sure you want to give up.",
        "In the basement, there's a door that leads to the same room, but in different decades. The only constant is a blue chair where someone is always sitting, humming to themselves. She's never spoken to or disturbed the person in the chair. Today, when she opens the door, the person is missing.",
        "One morning, she notices a strange symbol scratched into the door of her house. It looks like it's been there for years, but she's certain she's never seen it before. The more she stares at it, the more it seems to move.",
        "During a quiet walk in the woods, she hears whispers coming from a patch of trees. When she follows the sound, she discovers a weathered old book buried under the roots. The pages are filled with stories about a person who looks exactly like her.",
        "She discovers a library where every book is filled with the thoughts and memories of people who have vanished. One book catches her eye—it has her name on the spine, but the pages are blank except for a single sentence: \"You weren't supposed to find this.\" ",
        "He buys a painting at a flea market of a serene countryside. Over the weeks, he notices subtle changes—the clouds move, the grass sways, and one day, a figure appears in the distance, waving at him.",
        "Every night, she hears a train whistle outside her window, even though there are no tracks nearby. One night, she decides to follow the sound and finds an old, abandoned station. The train is waiting, and the conductor - a young man in his late 20s - looks exactly like her late father did at that age.",
        "She plants a seed in her backyard, and overnight, a strange plant grows. Its flowers bloom into objects she's lost throughout her life—a childhood toy, a missing earring, a letter she never sent. But the last flower holds something she doesn't recognize: a key to a door she's never seen.",
        "He starts receiving postcards in the mail with no return address. Each one depicts a place he's never been, but the messages are written in his handwriting. The last one reads: \"Don't go to the lighthouse.\"",
        "Every evening at sunset, the shadows in her apartment start to move on their own, acting out scenes from her life. It's delightful, until one night, they start acting out scenes she doesn't recognize—scenes that haven't happened yet.",
        "She finds an old music box in her grandmother's belongings. When she opens it, it plays a haunting melody that no one else can hear. Days later, she realizes the song is slowing down, and with it, so is time around her.",
        "The man at the bus stop is always reading the same book, but the title changes every day. Today, it's called *Your Life in Reverse*. He glances up at her and smiles, as if he knows she's been watching him for weeks.",
        "She wakes up to find her cat staring at the wall, unmoving, for hours. When she finally looks closer, she realizes the wall has no texture—it's perfectly smooth, like a blank canvas. The next morning, the wall has a door where there wasn't one before.",
        "He starts noticing that every time he blinks, the world shifts slightly. The colors are brighter, the air smells different, and people's faces seem… rearranged. One day, he blinks and finds himself standing in a version of his town where everyone speaks in whispers and the sky is a deep, unnatural green.",
        "She finds a pair of glasses on the sidewalk. When she puts them on, she can see people's memories floating above their heads like faint, flickering holograms. But when she looks in the mirror, she sees someone else wearing her face, staring back at her with a knowing smile.",
        "Every morning, he wakes up with a new tattoo on his arm. He doesn't remember getting them, but they're always intricately detailed and seem to tell a story. Today, the tattoo is of a door, slightly ajar, with a faint light spilling out. He swears he can feel a draft coming from it.",
        "She starts receiving voicemails from her own number. The messages are always the same: a faint, distorted voice repeating, 'You're not where you think you are.' One day, she calls the number back, and her own voice answers.",
        "The old piano in the corner of the room hasn't been played in years, but every night at midnight, it begins to play itself. The melody is beautiful but unsettling, and each note seems to make the room grow colder. One night, she sits down to play along, and the piano stops. The room goes silent, and she hears a faint whisper: 'You're not supposed to be here.'",
        "He finds a cassette tape labeled *Your Dreams* in a thrift store. When he plays it, he hears his own voice describing dreams he's never had—but they feel familiar, as if he's lived them in another life. The last track is just static, but if he listens closely, he can hear his name being called from somewhere far away.",
        "She notices that the moon has stopped moving across the sky. It just hangs there, perfectly still, casting an eerie silver light over the town. One night, she looks through a telescope and sees someone waving at her from the moon's surface. It's her.",
        "He starts finding small, handwritten notes in his pockets. They're always written in his handwriting, but he doesn't remember writing them. The latest one says, 'The man in the red hat is watching you.' He's never seen a man in a red hat—until today.",
        "She wakes up to find her bedroom window open, even though she locked it the night before. On the windowsill is a single feather, glowing faintly in the dark. When she touches it, she's overwhelmed by a memory that isn't hers: flying over a city she's never seen, under a sky filled with two moons.",
        "The old clock in the hallway has always been broken, but one day it starts ticking again. The hands move backward, and with each tick, she feels a strange pull, as if the room is unraveling around her. When the clock strikes midnight, she finds herself standing in a forest she doesn't recognize, with no idea how she got there.",
        "He starts noticing that every time he looks at a photograph, the people in it are slightly different. Their expressions change, their clothes shift, and sometimes they're looking directly at him. One day, he finds a photo of himself as a child, but the background is a place he's never been—and the child in the photo is smiling at him.",
        "She finds a small, locked box in the attic. When she finally manages to open it, she finds nothing inside but a faint, rhythmic sound, like a heartbeat. The sound grows louder the longer she holds the box, and soon she realizes it's coming from her own chest.",
        "Every time he walks past the mirror in the hallway, he catches a glimpse of someone standing behind him. When he turns around, no one is there. One day, he looks in the mirror and sees the figure standing in front of him, smiling. It's him, but older—and his eyes are completely black.",
        "She starts noticing that the birds outside her window are singing in perfect harmony, as if they're following a melody. One day, she hums along, and the birds suddenly stop. The next morning, she wakes up to find a single feather on her pillow, and the birds are gone.",
        "He finds an old rotary phone in the basement. When he picks it up, he hears a voice on the other end, whispering coordinates. He writes them down, not thinking much of it, until he realizes they lead to a place he's never been—but the voice on the phone sounds exactly like his own.",
        "She starts receiving letters from a stranger who claims to be her future self. The letters are filled with warnings and cryptic advice, but the handwriting is undeniably hers. The last letter simply says, 'Don't trust the man with the silver cane.' She's never seen a man with a silver cane—until today.",
        "The old oak tree in her backyard has always been there, but one day she notices a door carved into its trunk. It's small, barely large enough to crawl through, but when she opens it, she hears faint music coming from inside. The air smells like cinnamon and rain, and she feels an overwhelming urge to step inside.",
        "He wakes up to find that his shadow has disappeared. At first, he thinks it's a trick of the light, but then he notices something strange: whenever he's near other people, their shadows start to flicker and distort, as if they're trying to escape.",
        
        // New prompts
        "He suspects that whenever he's not looking, all of the clocks skip backwards a few seconds, sometimes up to a minute at a time.",
        "You find an old Polaroid camera at a yard sale. The photos it takes show the same scenes you're photographing, but everyone in them is wearing masks from their childhood memories.",
        "The elevator in your apartment building has started stopping at a floor that doesn't seem to exist. The doors open and it's a perfect replica of the same hallway on your floor, but everything feels fake and somehow 'wrong'.",
        "Your neighbor's cat speaks to you, but only in quotes from 1940s noir films. It seems increasingly concerned about something it sees in the mirror above your fireplace, something that hides behind the doorframe and only peeks out when you're not looking.",
        "Every time you use your microwave, it heats up your food perfectly but also changes one small detail in your kitchen - the color of a magnet, the text on a takeout menu, the pattern on your coffee mug.",
        "You start receiving mail addressed to yourself, but from different versions of you who made different life choices. Today's letter is from the you who became a deep-sea photographer in 1986.",
        "The old record player you inherited plays normal music when others are around, but when you're alone, it plays conversations from your future. You're starting to notice that you can change these conversations by rearranging the books on your shelf.",
        "Your houseplants have begun to grow memories instead of leaves. Each morning, you find small, crystalline droplets containing fragments of strangers' dreams clinging to the stems.",
        "The local diner's jukebox only plays songs that don't exist yet. The regulars don't seem to notice, but you've started recognizing the lyrics in random conversations weeks later.",
        "Your new smart home device speaks in your mother's voice, but only between 2:15 AM and 2:20 AM each day. It keeps cryptically warning you about a mistake you haven't made yet.",
        "The paintings in the museum are the same as always, but all the subjects have turned their backs. The security guards insist nothing has changed. Every time you go back to look at them, they've subtly shifted their positions.",
        "You've discovered that your morning commute takes exactly 47 minutes, regardless of your route, traffic, or mode of transportation. Even walking backwards or taking deliberate detours always results in a 47-minute journey.",
        "The fortune cookies at your favorite Chinese restaurant have started revealing memories you're certain aren't yours, but they feel more real than your actual memories. The restaurant owner just smiles and says, 'Ah, you've finally started ordering from the real menu.'",
        "Your dental fillings pick up radio signals from a station that only broadcasts people's last thoughts before falling asleep. Lately, everyone's thoughts have been about the same recurring dream.",
        "The vintage telephone booth outside your office building rings at exactly 3:47 PM every day. When you finally answer it, you hear yourself leaving a message, but you don't remember the conversation you're referencing.",
        "He had a dream. In his dream he was standing on the precipice of a great, ancient structure. The structure appears alien but he knows - deep in his bones - that it is of human make. As he watches, the titanic stone doors begin to open, silently, slowly. He is not afraid.",
    ]
    
    // Templates
    public let templates: [String: [String]] = [
        "personal": [
            "Describe a time you felt completely out of your comfort zone. What did you learn from it?",
            "Write about the happiest you've ever been. Describe every detail of the feeling. Leave nothing out.",
            "Have you ever had to deliver bad news to someone? How did you do it? How did they take it?",
            "Write about a time when [emotion] led you to [action]",
            "Describe [place] and why it fills you with [emotion]",
            "Share a memory of [object] that changed your perspective",
            "Reflect on a moment at [time] that taught you something valuable",
            "Write about meeting [person] and how they influenced your life",
            "Explore how [event] transformed your understanding of [concept]",
            "Describe the moment you realized [revelation] about yourself",
            "Write about a choice between [option] and [option] that defined your path",
            "Share how [place] became significant in your journey",
            "Reflect on how [person] challenged your perspective about [concept]",
            "Describe a time you collaborated with someone effectively on a task or project.",
            "Describe your perfect date, or your perfect outing with a friend.",
            "What place on Earth makes you the most content? Why?",
            "Without mentoning the name of the band, the lyrics, or the song title, describe your favorite song to someone who has never heard it.",
            "Without mentioning the title of the film, describe a scene that deeply moved you.",
            "What is the most interesting fact you know? How would you describe it to someone else?",
            "What is the most spontaneous thing you have ever done?",
            "What is the most interesting thing you have ever learned about yourself?",
            "What is the most interesting thing you have ever learned about someone else?",
            "Have you ever gotten away with telling a lie?",
            "What is the most interesting thing you have ever done to help someone else?",
        ],
        "mystery": [
            "A [character] discovers [object] in [place], revealing a hidden truth about their past",
            "A series of [unusual_event] leads a [character] to question everything they thought they knew",
            "When [object] vanishes from [place], [character] uncovers a conspiracy that goes deeper than anyone suspected",
            "A [character] begins noticing [unusual_pattern] that everyone else seems to ignore",
            "In [place], [character] finds evidence of [supernatural_occurrence] that changes everything",
            "Every [time_period], [object] appears on [character]'s doorstep. Each time it appears, it contains a cryptic clue.",
            "During [event], a [character] witnesses something that makes them doubt [person]'s true identity",
            "An anonymous letter warns [character] about [unusual_event] before it happens",
            "The disappearance of [object] leads to the discovery of a hidden [place] beneath the city",
            "[character] inherits a [object] that seems to predict [unusual_event]"
        ],
        "science fiction": [
            "In a world where [technology] allows humans to [ability], one person discovers its terrifying potential",
            "On [planet], researchers encounter [phenomenon] that challenges everything they understand about [concept]",
            "A malfunction in [tech_device] triggers [unusual_event] across [location], forcing humanity to adapt",
            "When [AI_system] begins to [ability], humanity faces an unprecedented choice",
            "[character] discovers [discovery] that will forever change our relationship with [concept]",
            "The first colonists on [planet] encounter [phenomenon] that seems to respond to human [emotion]",
            "A breakthrough in [technology] reveals an uncomfortable truth about human [concept]",
            "When [character] tests a new [tech_device], they accidentally create a bridge between [location] and [location]",
            "The [AI_system] presents humanity with a solution to [disaster], but at an impossible cost",
            "A time traveler arrives with a warning about [technology] and its role in [unusual_event]",
        ],
        "fantasy": [
            "[magical_creature] appears in [mundane_place], seeking help to recover [magical_object]",
            "When [character] inherits an ancient [magical_object], they discover their destiny as [magic_type]",
            "In a world where [magic_type] is common, [character] must prevent [disaster]",
            "During [magical_time], [character] discovers their true heritage through [magical_effect]",
            "The last [magical_object] in existence awakens, bringing [magical_effect] to [mundane_place]",
            "A forgotten prophecy about [magical_creature] begins unfolding in modern-day [mundane_place]",
            "[character] discovers they can communicate with [magical_creature] through [magical_object]",
            "An ancient [magical_effect] returns to the world during [magical_time], changing [character] forever",
            "The boundary between [mundane_place] and a realm of [magical_creature] begins to blur",
            "When [character] accidentally activates [magical_object], it transforms [mundane_place] into [magical_effect]"
        ],
        "romance": [
            "Two rival [profession] find themselves forced to [activity] together, sparking unexpected feelings",
            "At [romantic_place], [character] meets someone who shares their passion for [interest]",
            "A misunderstanding over [object] brings two unlikely people together in [romantic_place]",
            "When [character] helps [other_character] with [task], they discover a deeper connection",
            "During [event], two strangers realize they share an extraordinary [connection] that defies explanation",
            "A chance encounter at [romantic_place] leads to a series of serendipitous meetings between [character] and their mysterious admirer",
            "Two people from different worlds find common ground while trapped together during [event]",
            "[character] receives anonymous love letters that mysteriously lead them to [romantic_place]",
            "A shared [interest] brings rivals together in an unexpected way during [event]",
            "When [character]'s carefully planned [task] goes awry, an unexpected helper turns their world upside down"
        ],
        "horror": [
            "Every [time_period], [creepy_event] haunts the residents of [location]",
            "A [character] begins noticing [unusual_pattern] that becomes increasingly sinister",
            "After finding [object] in [location], the [character] experiences [supernatural_occurrence]",
            "In [location], [character] uncovers a terrifying truth about [supernatural_occurrence]",
            "Strange [phenomena] begin to manifest whenever [trigger_event] happens",
            "A series of [unusual_pattern] leads [character] to discover a dark secret about [location]",
            "A [character] inherits [object] that seems to bring [supernatural_occurrence] to anyone who possesses it",
            "During [time_period], [location] transforms into something that defies natural law",
            "An ancient [phenomena] awakens beneath [location], affecting everyone in unexpected ways",
            "A [character] realizes their recurring nightmares about [supernatural_occurrence] are becoming reality"
        ]
    ]
    
    private let replacements: [String: [String]] = [
        "emotion": ["joy", "fear", "hope", "regret", "excitement", "nostalgia", "wonder", "anxiety"],
        "action": ["make a life-changing decision", "embark on an unexpected journey", "make a remarkable discovery", "face a moment of truth", "look at a friendship in a new way"],
        "place": ["an abandoned library", "a bustling cafe", "a quiet garden", "a hidden beach", "an old bookstore"],
        "object": ["an old photograph", "a mysterious letter", "a forgotten book", "an antique watch", "a strange device", "a family heirloom", "a precious jewel", "a unique statuette", "a small toy", "an old, worn-out coat"],
        "time": ["sunrise", "midnight", "a stormy evening", "a quiet afternoon", "a foggy morning"],
        "person": ["a stranger who changed everything", "an old friend from childhood", "a mysterious neighbor", "a wise elder", "an unexpected visitor", "a long lost sibling", "a former lover", "an old colleague", "a stranger", "a strange young man", "a strange young woman", "a precocious teenager"],
        "character": ["retired teacher", "curious child", "local artist", "mysterious stranger", "determined scientist", "plucky reporter", ],
        "revelation": ["the true meaning of happiness", "what really matters in life", "your hidden strengths", "the power of forgiveness", "the importance of letting go", "your authentic self", "the value of uncertainty", "the beauty of imperfection"],
        "option": ["following your dreams", "staying in your comfort zone", "listening to others", "trusting your instincts", "taking a risk", "playing it safe", "following tradition", "breaking free"],
        "unusual_event": ["unexplained disappearances", "mysterious symbols appearing overnight", "strange coincidences", "prophetic dreams"],
        "technology": ["dream recording technology", "memory transfer devices", "time manipulation", "thought translation software", "reality alteration machines"],
        "ability": ["reshape memories at will", "predict the immediate future", "alter local reality", "connect with other minds", "transcend physical time"],
        "planet": ["a distant moon colony", "terraformed Mars", "a mysterious exoplanet", "an abandoned space station", "a quantum realm outpost"],
        "phenomenon": ["a living crystalline structure", "an ancient alien artifact", "a self-aware machine", "a reality-bending energy field"],
        "tech_device": ["the quantum network", "the neural interface", "the time dilation field", "the reality engine"],
        "AI_system": ["the city's governing AI", "the global defense network", "the quantum consciousness", "the digital oracle"],
        "discovery": ["a new form of consciousness", "a bridge to parallel universes", "a fundamental law of reality", "an ancient technological wonder"],
        "concept": ["time itself", "human consciousness", "perceived reality", "existence", "humanity's future"],
        "magical_creature": ["an ancient phoenix", "a shape-shifting dragon", "a time-traveling unicorn", "a reality-bending spirit"],
        "mundane_place": ["the local coffee shop", "the city library", "the busy subway station", "the central park", "the history museum"],
        "magical_object": ["an enchanted mirror", "a prophecy-telling crystal", "a time-turning hourglass", "a truth-revealing pendant"],
        "magic_type": ["a dream walker", "an element bender", "a shape shifter", "a time weaver", "a mind reader"],
        "disaster": ["an eternal winter", "a magic-draining plague", "a collapse of reality", "a world-ending prophecy"],
        "magical_effect": ["mysterious floating lights", "enchanted singing winds", "living dancing shadows", "prophetic whispering dreams"],
        "magical_time": ["the blood moon", "the solar eclipse", "the midnight hour", "the autumn equinox"],
        "profession": ["pastry chefs", "mystery writers", "restoration artists", "classical musicians", "research scientists"],
        "activity": ["organize a charity festival", "solve a local mystery", "restore a historic landmark", "create a community masterpiece"],
        "romantic_place": ["a rooftop garden at sunset", "a hidden vintage bookstore", "a cozy cafe in autumn", "a moonlit beach"],
        "interest": ["collecting rare books", "studying ancient histories", "mapping the stars", "restoring lost art", "exploring world cuisines"],
        "other_character": ["their childhood rival", "a mysterious newcomer", "an unlikely ally", "an inspiring friend"],
        "task": ["an ambitious community project", "a challenging restoration", "a once-in-a-lifetime presentation", "a meaningful celebration"],
        "connection": ["a shared prophetic dream", "an intertwined past life", "a rare magical talent", "an inexplicable bond"],
        "event": ["a lunar eclipse festival", "a mysterious art exhibition", "a winter solstice celebration", "an ancient ceremony"],
        "time_period": ["the full moon", "the stroke of midnight", "a stormy night", "a foggy morning", "the twilight hour"],
        "creepy_event": ["shadows moving independently", "objects rearranging themselves", "voices whispering names", "reflections acting independently"],
        "unusual_pattern": ["recurring prophetic nightmares", "unexplained time losses", "appearing and vanishing symbols", "impossible sounds"],
        "supernatural_occurrence": ["haunting visions of the future", "inexplicable disappearances", "reality-bending phenomena", "dark prophecies", "strange visions", "supernatural occurences", "ghostly sightings in the woods", "strange noises coming from the outskirts of town", "lights in the sky at night on the horizon"],
        "location": ["an abandoned Victorian mansion", "a forgotten underground tunnel", "a mysteriously empty hospital", "a remote mountain cabin"],
        "phenomena": ["ghostly apparitions", "time anomalies", "reality distortions", "psychic impressions"],
        "trigger_event": ["the old clock strikes midnight", "the full moon rises", "the morning fog rolls in", "the ancient lights flicker"]
    ]
    
    private init() {
        resetUnusedDreamyPrompts()
    }
    
    nonisolated func resetUnusedDreamyPrompts() {
        Task { await _resetUnusedDreamyPrompts() }
    }
    
    private func _resetUnusedDreamyPrompts() {
        unusedDreamyPrompts = dreamyPrompts.shuffled()
    }
    
    public func fillTemplate(_ template: String) -> String {
        var filledTemplate = template
        
        // Find all placeholders in [brackets]
        let pattern = "\\[([^\\]]+)\\]"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(template.startIndex..., in: template)
        let matches = regex?.matches(in: template, range: range) ?? []
        
        // Replace each placeholder with a random appropriate word
        for match in matches.reversed() {
            if let keyRange = Range(match.range(at: 1), in: template) {
                let key = String(template[keyRange])
                if let options = replacements[key],
                   let replacement = options.randomElement() {
                    if let replaceRange = Range(match.range, in: filledTemplate) {
                        filledTemplate = filledTemplate.replacingCharacters(in: replaceRange, with: replacement)
                    }
                }
            }
        }
        
        return filledTemplate
    }
    
    func generatePrompt(for genre: PromptGenre) async -> GeneratedPrompt {
        // Special handling for Dreamy prompts
        if genre == .dreamy {
            logger.info("Generating prompt for Dreamy genre")
            
            // Check if we have a valid cached AI prompt
            if let cachedPrompt = cachedAIPrompt,
               let lastDate = lastAIPromptDate,
               Calendar.current.isDate(lastDate, inSameDayAs: Date()) {
                logger.info("Using cached AI-generated Dreamy prompt from \(lastDate)")
                return cachedPrompt
            }
            
            // Check network connectivity first
            let isOnline = await MainActor.run { NetworkMonitor.shared.isConnected }
            
            if !isOnline {
                logger.info("Device is offline, using local Dreamy prompts")
                // If offline, use local prompts directly
                if unusedDreamyPrompts.isEmpty {
                    logger.info("Resetting unused Dreamy prompts")
                    _resetUnusedDreamyPrompts()
                }
                
                guard !unusedDreamyPrompts.isEmpty else {
                    logger.error("No unused Dreamy prompts available")
                    return GeneratedPrompt(text: "Error: No local Dreamy prompts available.", source: .local)
                }
                
                let localPrompt = unusedDreamyPrompts.removeLast()
                logger.info("Using local Dreamy prompt while offline")
                return GeneratedPrompt(text: localPrompt, source: .local)
            }
            
            // First check if we can generate an AI prompt - use isolated check to avoid UI updates during view rendering
            let canGenerate = await limitManager.canGenerateAIPrompt()
            
            // Try to generate a new AI prompt if allowed
            if canGenerate {
                do {
                    let aiGeneratedPrompt = try await deepSeekClient.generateDreamyPrompt()
                    cachedAIPrompt = aiGeneratedPrompt
                    lastAIPromptDate = Date()
                    logger.info("Successfully cached new AI-generated Dreamy prompt")
                    return aiGeneratedPrompt
                } catch {
                    logger.error("Error generating AI prompt: \(error.localizedDescription)")
                }
            } else {
                logger.info("Falling back to local Dreamy prompts")
            }
            
            if unusedDreamyPrompts.isEmpty {
                logger.info("Resetting unused Dreamy prompts")
                _resetUnusedDreamyPrompts()
            }
            guard !unusedDreamyPrompts.isEmpty else {
                logger.error("No unused Dreamy prompts available")
                return GeneratedPrompt(text: "Error: No local Dreamy prompts available.", source: .local)
            }
            let localPrompt = unusedDreamyPrompts.removeLast()
            logger.info("Using local Dreamy prompt as fallback")
            return GeneratedPrompt(text: localPrompt, source: .local)
        }
        
        // Regular template-based generation for other genres
        let key = genre.rawValue.lowercased()
        guard let genreTemplates = templates[key],
              let template = genreTemplates.randomElement() else {
            logger.warning("No template found for genre: \(key), using default prompt")
            return GeneratedPrompt(text: "Write about your day", source: .local)
        }
        
        let prompt = fillTemplate(template)
        logger.info("Generated template-based prompt for genre: \(key)")
        return GeneratedPrompt(text: prompt, source: .local)
    }
    
    // Explicit method to generate a local prompt when needed as fallback
    func generateLocalPromptFallback(for genre: PromptGenre) async -> GeneratedPrompt? {
        logger.info("Generating local fallback prompt for genre: \(genre.rawValue)")
        
        if genre == .dreamy {
            if unusedDreamyPrompts.isEmpty {
                logger.info("Resetting unused Dreamy prompts for fallback")
                _resetUnusedDreamyPrompts()
            }
            
            guard !unusedDreamyPrompts.isEmpty else {
                logger.error("No unused Dreamy prompts available for fallback")
                return nil
            }
            
            let localPrompt = unusedDreamyPrompts.removeLast()
            logger.info("Using local Dreamy prompt for API limit fallback")
            return GeneratedPrompt(text: localPrompt, source: .local)
        } else {
            // For other genres, generate from templates
            let key = genre.rawValue.lowercased()
            guard let genreTemplates = templates[key],
                  let template = genreTemplates.randomElement() else {
                logger.error("No templates found for genre: \(genre.rawValue)")
                return GeneratedPrompt(text: "Write about your day", source: .local)
            }
            
            let prompt = fillTemplate(template)
            logger.info("Generated template-based fallback prompt for genre: \(key)")
            return GeneratedPrompt(text: prompt, source: .local)
        }
    }
    
    // Method for testing grammar checking (now just returns the raw prompt twice)
    func generatePromptWithGrammarCheck(for genre: PromptGenre) async -> (raw: String, corrected: String) {
        // Special handling for Dreamy prompts
        if genre == .dreamy {
            if unusedDreamyPrompts.isEmpty {
                _resetUnusedDreamyPrompts()
            }
            let rawPrompt = unusedDreamyPrompts.removeLast()
            // Return the same raw prompt for both values
            return (rawPrompt, rawPrompt)
        }
        
        // Regular template-based generation for other genres
        let key = genre.rawValue.lowercased()
        guard let genreTemplates = templates[key],
              let template = genreTemplates.randomElement() else {
            let defaultPrompt = "Write about your day"
            return (defaultPrompt, defaultPrompt)
        }
        
        let rawPrompt = fillTemplate(template)
        // Return the same raw prompt for both values
        return (rawPrompt, rawPrompt)
    }
}

// Extension to add base prompts for each genre
extension PromptGenre {
    var basePrompt: String {
        switch self {
        case .basic:
            return "Write a personal reflection about"
        case .mystery:
            return "Create a story where"
        case .sciFi:
            return "Imagine a future where"
        case .fantasy:
            return "In a world of magic,"
        case .romance:
            return "Tell a story about"
        case .horror:
            return "Write about a situation where"
        case .dreamy:
            return "Write about a Dreamy occurrence"
        }
    }
}
