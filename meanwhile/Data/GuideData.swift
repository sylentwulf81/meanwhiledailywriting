//
//  GuideData.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/26/25.
//

import SwiftUI

// Define a BulletPoint struct
struct BulletPoint: Identifiable {
    let id = UUID()
    var title: String
    var description: String
    
    // Convenience initializer for when you only want a title
    init(title: String, description: String = "") {
        self.title = title
        self.description = description
    }
}

// Callout card for important quotes or ideas
struct CalloutCard: Identifiable {
    let id = UUID()
    let text: String
    let type: CalloutType
    
    enum CalloutType: String {
        case insight = "insight"
        case tip = "tip"
        case quote = "quote"
        case warning = "warning"
    }
}

// Paragraph structure for better spacing and formatting
struct GuideParagraph: Identifiable {
    let id = UUID()
    let text: String
    let callout: CalloutCard?
    
    init(text: String, callout: CalloutCard? = nil) {
        self.text = text
        self.callout = callout
    }
}

// Simplified subsection structure
struct GuideSubsection: Identifiable {
    let id = UUID()
    let title: String
    let heading: String
    let paragraphs: [GuideParagraph]
    let bulletPoints: [BulletPoint]
    let conclusion: String
    let isPremium: Bool
    
    init(title: String, heading: String, paragraphs: [GuideParagraph], bulletPoints: [BulletPoint], conclusion: String, isPremium: Bool = false) {
        self.title = title
        self.heading = heading
        self.paragraphs = paragraphs
        self.bulletPoints = bulletPoints
        self.conclusion = conclusion
        self.isPremium = isPremium
    }
}

// Main guide section contains subsections
struct GuideSection: Identifiable {
    let id = UUID()
    let title: String
    let introduction: String
    let subsections: [GuideSubsection]
    let isPremium: Bool
    
    init(title: String, introduction: String, subsections: [GuideSubsection], isPremium: Bool = false) {
        self.title = title
        self.introduction = introduction
        self.subsections = subsections
        self.isPremium = isPremium
    }
}

// Repository of all guide content
struct GuideData {
    static let guides: [GuideSection] = [
        GuideSection(
            title: "Writing Fundamentals",
            introduction: "Writing - specifically fiction writing - is storytelling. It's the art of creating characters, worlds, and events that may not exist in reality but feel real to the reader. Through fiction, we explore the human experience and connect with others across time and space.",
            subsections: [
                GuideSubsection(
                    title: "Getting Started",
                    heading: "Beginning Your Fiction Writing Journey",
                    paragraphs: [
                        GuideParagraph(
                            text: "Starting a writing practice doesn't require special equipment or formal training—just curiosity and commitment. Many writers find that establishing a few simple habits helps them develop consistency."
                        ),
                        GuideParagraph(
                            text: "Creating a dedicated writing space signals to your brain that it's time to focus. This could be as simple as a favorite chair or as elaborate as a home office. The key is having a space associated with writing."
                        ),
                        GuideParagraph(
                            text: "Setting aside regular writing time, even just 15-30 minutes daily, builds momentum and helps overcome resistance. Many successful authors write at the same time each day, treating it as a non-negotiable appointment.",
                            callout: CalloutCard(
                                text: "\"Don't wait for inspiration. It comes while one is working.\" — Henri Matisse",
                                type: .quote
                            )
                        ),
                        GuideParagraph(
                            text: "Carrying a small notebook (physical or digital) can help you catch ideas before they evaporate. Our brains generate creative connections throughout the day, particularly during relaxed states like showering or walking."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(title: "Create a dedicated writing space"),
                        BulletPoint(title: "Schedule regular writing time - make it a habit"),
                        BulletPoint(title: "Keep a notebook for capturing ideas"),
                        BulletPoint(title: "Read widely in your genre - but don't let it limit you")
                    ],
                    conclusion: "Start small with short exercises before tackling larger projects. Success breeds confidence, and finishing smaller pieces builds the skills needed for longer works."
                ),
                
                GuideSubsection(
                    title: "Elements of Story",
                    heading: "The Building Blocks of Fiction",
                    paragraphs: [
                        GuideParagraph(
                            text: "Stories have existed in every human culture throughout history. While styles and forms vary widely, certain fundamental elements appear consistently across traditions and time periods."
                        ),
                        GuideParagraph(
                            text: "Understanding these core components gives you a framework for crafting compelling fiction, whether you're writing flash fiction or an epic series.",
                            callout: CalloutCard(
                                text: "Rules exist so you can break them effectively. Master the fundamentals before experimenting with form.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Each element contributes differently to your story, and how you balance them creates your unique narrative signature. Some writers excel at character development, while others craft intricate plots or vivid settings."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Setting",
                            description: "The time, place, and environment where your story unfolds. Setting can be minimal or richly detailed, but always shapes how characters behave and events unfold."
                        ),
                        BulletPoint(
                            title: "Characters",
                            description: "The beings (human or otherwise) who drive your story forward. Characters with clear motivations, flaws, and growth arcs create emotional investment."
                        ),
                        BulletPoint(
                            title: "Plot",
                            description: "The sequence of events that form your narrative. Plot answers 'what happens' and provides the framework for your story's journey."
                        ),
                        BulletPoint(
                            title: "Conflict",
                            description: "The obstacles, challenges, and tensions that create narrative movement. Without conflict, there is no story—only description."
                        ),
                        BulletPoint(
                            title: "Theme",
                            description: "The underlying message, question, or insight your story explores. Theme emerges naturally from how plot, character, and setting interact."
                        ),
                        BulletPoint(
                            title: "Genre",
                            description: "The category or style of story that establishes conventions and reader expectations. Genre influences everything from pacing and tone to character archetypes and plot structures."
                        )
                    ],
                    conclusion: "How these elements interact creates the unique structure of your story. You can emphasize different elements depending on your strengths and the needs of your particular narrative."
                ),
                
                GuideSubsection(
                    title: "Setting Development",
                    heading: "Creating Vivid Story Worlds",
                    paragraphs: [
                        GuideParagraph(
                            text: "Setting encompasses the time, place, and environment where your story unfolds. Far from being mere backdrop, effective settings become active participants in your narrative, influencing plot and character development."
                        ),
                        GuideParagraph(
                            text: "The most memorable settings appeal to multiple senses. Beyond visual descriptions, consider how your story world sounds, smells, tastes, and feels to create an immersive experience.",
                            callout: CalloutCard(
                                text: "Setting does more than establish where and when—it reveals mood, reinforces theme, and creates opportunities for conflict.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Settings can reflect or contrast with characters' internal states. A bright, cheerful location can heighten a character's depression, while a gloomy setting might emphasize a moment of joy or revelation."
                        ),
                        GuideParagraph(
                            text: "Cultural and historical research enriches settings beyond physical description. Understanding social norms, political tensions, and everyday life in your chosen setting creates authenticity and depth."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Engage multiple senses",
                            description: "Include sensory details beyond the visual—sounds, smells, textures, and tastes that make your world tangible."
                        ),
                        BulletPoint(
                            title: "Create meaningful constraints",
                            description: "Every setting has limitations that can generate conflict or force characters to adapt in interesting ways."
                        ),
                        BulletPoint(
                            title: "Connect setting to theme",
                            description: "Choose environmental elements that reinforce or comment on your story's larger thematic concerns."
                        ),
                        BulletPoint(
                            title: "Establish emotional resonance",
                            description: "Develop settings that evoke specific emotional responses that complement your narrative goals."
                        ),
                        BulletPoint(
                            title: "Balance detail and pacing",
                            description: "Provide enough description to immerse readers without slowing the narrative momentum."
                        )
                    ],
                    conclusion: "Whether you're writing contemporary realism or building entire fantasy worlds, your setting should feel lived-in and authentic. The most compelling settings function as characters themselves—dynamic, multifaceted, and essential to the story you're telling."
                ),
                
                GuideSubsection(
                    title: "Plot Development",
                    heading: "Crafting Compelling Story Arcs",
                    paragraphs: [
                        GuideParagraph(
                            text: "Plot is the sequence of events that drives your narrative forward. A strong plot engages readers with clear cause-and-effect relationships that feel both surprising and inevitable."
                        ),
                        GuideParagraph(
                            text: "While there are many plot structures, the classic dramatic arc remains effective across genres. This structure includes exposition, rising action, climax, falling action, and resolution.",
                            callout: CalloutCard(
                                text: "The best plots make readers think, 'I never saw that coming, but it couldn't have happened any other way.'",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Effective plots balance predictability with surprise. Readers enjoy recognizing familiar patterns, but they also crave unexpected twists that challenge assumptions and create emotional impact."
                        ),
                        GuideParagraph(
                            text: "Regardless of genre or structure, meaningful plots show transformation. Something significant—whether a character, relationship, or world—must be different at the end than it was at the beginning."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Start with a hook",
                            description: "Begin with an engaging situation or question that immediately pulls readers into your story world."
                        ),
                        BulletPoint(
                            title: "Create rising complications",
                            description: "Escalate the stakes and challenges as your story progresses, making each obstacle more difficult than the last."
                        ),
                        BulletPoint(
                            title: "Build to a climax",
                            description: "Design a pivotal moment where tensions peak and key conflicts reach their breaking point."
                        ),
                        BulletPoint(
                            title: "Provide meaningful resolution",
                            description: "Resolve core conflicts in ways that satisfy emotionally while honoring the story's internal logic."
                        ),
                        BulletPoint(
                            title: "Balance predictability and surprise",
                            description: "Fulfill some reader expectations while subverting others in meaningful (not arbitrary) ways."
                        )
                    ],
                    conclusion: "Remember that plot exists to serve character and theme. The most powerful plots emerge from the specific desires, fears, and choices of your characters, not from external formulas or arbitrary twists."
                ),
                
                GuideSubsection(
                    title: "Conflict and Tension",
                    heading: "Creating Meaningful Story Problems",
                    paragraphs: [
                        GuideParagraph(
                            text: "Conflict is the engine that drives stories forward. Without meaningful obstacles and tensions, narratives lack momentum and readers have little reason to keep turning pages."
                        ),
                        GuideParagraph(
                            text: "While external conflicts (character vs. character, character vs. nature, character vs. society) create dramatic events, internal conflicts (character vs. self) often provide the emotional resonance that makes stories memorable.",
                            callout: CalloutCard(
                                text: "The most compelling stories often layer multiple types of conflict, with external challenges reflecting or amplifying internal struggles.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Tension differs from conflict—it's the anticipation of potential conflict. Skillful writers create tension through foreshadowing, time pressure, unanswered questions, and situations where multiple positive outcomes cannot coexist."
                        ),
                        GuideParagraph(
                            text: "Escalating conflicts naturally is crucial for maintaining reader engagement. As your story progresses, the stakes should increase and conflicts should become more complex or difficult to resolve."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "External vs. Internal Conflict",
                            description: "Balance outward obstacles with inner struggles to create multidimensional tension."
                        ),
                        BulletPoint(
                            title: "High Stakes",
                            description: "Ensure something meaningful is at risk for your characters, whether physical, emotional, or philosophical."
                        ),
                        BulletPoint(
                            title: "Escalating Complications",
                            description: "Increase the difficulty or complexity of challenges as your story progresses."
                        ),
                        BulletPoint(
                            title: "Meaningful Resistance",
                            description: "Create antagonistic forces that specifically challenge your protagonist's weaknesses or values."
                        ),
                        BulletPoint(
                            title: "Moral Dilemmas",
                            description: "Force characters to choose between competing values or imperfect options with no clear right answer."
                        )
                    ],
                    conclusion: "The most satisfying conflicts aren't simply obstacles to overcome but challenges that force characters to grow, change their perspective, or make difficult choices that reveal their true values and priorities."
                ),
                
                GuideSubsection(
                    title: "Thematic Development",
                    heading: "Exploring Meaningful Ideas in Fiction",
                    paragraphs: [
                        GuideParagraph(
                            text: "Theme is what your story says about life, human nature, or the world. While plot and characters entertain, theme provides the deeper resonance that stays with readers long after they finish your story."
                        ),
                        GuideParagraph(
                            text: "Unlike a moral or message, effective themes emerge organically from character choices and plot events rather than being imposed by the author. The most powerful themes invite readers to think rather than telling them what to believe.",
                            callout: CalloutCard(
                                text: "Theme is what happens when plot, character, and setting interact meaningfully. It's discovered through writing, not decided beforehand.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Complex stories often explore multiple related themes or different facets of a central theme. This thematic layering creates richness and allows different readers to connect with various aspects of your story."
                        ),
                        GuideParagraph(
                            text: "Theme can be explored through symbolism, recurring motifs, character transformations, setting details, and dialogue. The more varied your thematic techniques, the more subtly you can develop your ideas."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Universal Human Experiences",
                            description: "Focus on enduring aspects of the human condition—love, loss, identity, power, belonging—that resonate across cultures and time."
                        ),
                        BulletPoint(
                            title: "Thematic Contrast",
                            description: "Present different perspectives on your theme through characters who embody conflicting viewpoints or approaches."
                        ),
                        BulletPoint(
                            title: "Symbolic Elements",
                            description: "Use objects, settings, or recurring imagery that metaphorically represent abstract concepts related to your theme."
                        ),
                        BulletPoint(
                            title: "Character Transformation",
                            description: "Show how characters' evolving understanding of the thematic question reflects the story's deeper meaning."
                        ),
                        BulletPoint(
                            title: "Avoid Preaching",
                            description: "Let readers draw their own conclusions rather than explicitly stating the theme or moral of your story."
                        )
                    ],
                    conclusion: "The most memorable stories balance entertainment with meaning. While readers may initially engage with your plot and characters, it's often your thematic exploration that determines whether your story will linger in their thoughts and influence their perspective."
                ),
                
                GuideSubsection(
                    title: "Genre Conventions",
                    heading: "Understanding and Using Story Categories",
                    paragraphs: [
                        GuideParagraph(
                            text: "Genre is much more than a marketing category—it's a set of established conventions and reader expectations that provides structure for both writers and readers. Understanding genre helps you connect with the right audience and leverage existing storytelling traditions."
                        ),
                        GuideParagraph(
                            text: "Each genre has both explicit and implicit rules governing elements like pacing, character types, plot structures, and emotional payoffs. These conventions exist not to limit creativity but to create a shared language between author and reader.",
                            callout: CalloutCard(
                                text: "The most innovative stories often understand genre conventions deeply—then strategically subvert them in ways that surprise and delight readers.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Cross-genre fiction combines elements from multiple categories, creating fresh reading experiences while still providing enough familiar territory for readers to navigate the story. This approach can revitalize traditional genres and reach broader audiences."
                        ),
                        GuideParagraph(
                            text: "As cultural contexts change, genres evolve. Staying current with developments in your chosen genre helps you participate in ongoing conversations within that tradition while ensuring your work feels contemporary rather than dated."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Identify Core Conventions",
                            description: "Recognize the essential elements that define your genre, from character archetypes to expected plot beats and tonal qualities."
                        ),
                        BulletPoint(
                            title: "Meet Reader Expectations",
                            description: "Deliver the emotional experiences readers seek from your genre while finding fresh ways to provide those satisfactions."
                        ),
                        BulletPoint(
                            title: "Break Rules Purposefully",
                            description: "Understand which conventions can be bent or broken, and ensure those departures serve the story rather than confusing readers."
                        ),
                        BulletPoint(
                            title: "Study Contemporary Examples",
                            description: "Read current successful works in your genre to understand how it has evolved and what today's readers expect."
                        ),
                        BulletPoint(
                            title: "Find Your Unique Voice",
                            description: "Discover what personal perspective or approach you can bring to your genre that hasn't been seen before."
                        )
                    ],
                    conclusion: "Genre isn't a formula but a framework—a starting point that provides structure while leaving endless room for individual creativity. The most successful genre writers understand these boundaries while finding fresh territory within them, or thoughtfully expanding them in ways readers can follow."
                ),
                
                GuideSubsection(
                    title: "Character Development",
                    heading: "Creating People Who Feel Real",
                    paragraphs: [
                        GuideParagraph(
                            text: "Memorable characters form the heart of compelling fiction. Readers may forget intricate plot details, but they remember characters who feel authentic and emotionally resonant."
                        ),
                        GuideParagraph(
                            text: "Great characters have both external traits (appearance, speech patterns, behaviors) and internal lives (thoughts, beliefs, desires, fears). Developing both dimensions creates depth.",
                            callout: CalloutCard(
                                text: "Know far more about your characters than you ever reveal to readers. Their hidden depths will infuse your writing with authenticity.",
                                type: .tip
                            )
                        ),
                        GuideParagraph(
                            text: "Character development doesn't mean characters must change dramatically. Some of literature's most enduring characters are memorable precisely because they resist change while the world around them transforms."
                        ),
                        GuideParagraph(
                            text: "Effective antagonists believe they're the heroes of their own stories. Their motivations should be as compelling and understandable as your protagonist's, even if readers ultimately disagree with their methods or conclusions."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Give them clear motivations",
                            description: "Every character should want something, even if it's just a glass of water. Desires drive actions and create conflict."
                        ),
                        BulletPoint(
                            title: "Create internal and external conflicts",
                            description: "External obstacles test characters, but internal contradictions and dilemmas reveal their true nature."
                        ),
                        BulletPoint(
                            title: "Develop distinct voices",
                            description: "Each character should speak, think, and act in ways that reflect their unique background, personality, and circumstances."
                        ),
                        BulletPoint(
                            title: "Allow growth and change",
                            description: "Characters who learn, evolve, or reveal new facets of themselves keep readers engaged and invested."
                        ),
                        BulletPoint(
                            title: "Make them flawed but sympathetic",
                            description: "Perfect characters are boring. Imperfections create relatability and opportunities for growth."
                        )
                    ],
                    conclusion: "Ultimately, strong characters make choices that reveal who they are. Through their decisions—especially difficult ones with meaningful consequences—readers discover a character's true nature and values."
                )
            ],
            isPremium: false
        ),
        
        GuideSection(
            title: "Why Writing Matters",
            introduction: "Writing is one of humanity's most powerful tools for communication, self-expression, and meaning-making. Beyond its practical applications, writing offers unique benefits for personal growth, cognitive development, and emotional wellbeing.",
            subsections: [
                GuideSubsection(
                    title: "Personal Benefits",
                    heading: "How Writing Enhances Your Life",
                    paragraphs: [
                        GuideParagraph(
                            text: "Regular writing practice offers benefits that extend far beyond improving your craft. Many writers discover that the process itself brings unexpected rewards for mental clarity and emotional health."
                        ),
                        GuideParagraph(
                            text: "Writing helps organize scattered thoughts into coherent patterns. The act of capturing ideas on paper (or screen) creates distance that allows for more objective analysis and deeper understanding.",
                            callout: CalloutCard(
                                text: "\"I write entirely to find out what I'm thinking.\" — Joan Didion",
                                type: .quote
                            )
                        ),
                        GuideParagraph(
                            text: "Numerous studies show that expressive writing about difficult experiences can reduce stress, improve immune function, and increase psychological wellbeing. This happens partly because writing helps process emotions by giving them concrete form."
                        ),
                        GuideParagraph(
                            text: "Writing also strengthens memory and cognitive function. The combination of fine motor skills and linguistic processing engages multiple brain regions in ways that typing alone doesn't match."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Clarity of thought",
                            description: "Writing forces you to organize and articulate ideas that might otherwise remain vague impressions."
                        ),
                        BulletPoint(
                            title: "Emotional processing",
                            description: "Expressing feelings through writing provides psychological distance and perspective on difficult experiences."
                        ),
                        BulletPoint(
                            title: "Memory improvement",
                            description: "The physical act of writing enhances retention and recall of information."
                        ),
                        BulletPoint(
                            title: "Stress reduction",
                            description: "Regular journaling or creative writing lowers stress hormones and improves mood."
                        ),
                        BulletPoint(
                            title: "Self-discovery",
                            description: "Writing reveals patterns in your thinking and helps uncover deeply held values and beliefs."
                        )
                    ],
                    conclusion: "Even fifteen minutes of daily writing can significantly impact your mental wellbeing and cognitive clarity. The benefits accumulate over time, creating a virtuous cycle of improved thinking and emotional regulation."
                ),
                
                GuideSubsection(
                    title: "Professional Impact",
                    heading: "Writing as a Career Advantage",
                    paragraphs: [
                        GuideParagraph(
                            text: "In today's information-dense workplace, strong writing skills distinguish you regardless of your industry or role. Clear communication prevents misunderstandings, saves time, and builds trust with colleagues and clients."
                        ),
                        GuideParagraph(
                            text: "Leadership and writing ability are strongly correlated. Those who express ideas clearly in writing often advance more quickly because they can influence decisions and articulate vision effectively.",
                            callout: CalloutCard(
                                text: "Strong writers often rise faster professionally because they can multiply their impact through clear, persuasive communication.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Digital communication has increased the importance of writing across all professions. Email, messaging platforms, and documentation mean that written expression is no longer limited to traditionally \"creative\" roles."
                        ),
                        GuideParagraph(
                            text: "Even in technical fields, the ability to explain complex concepts in accessible language creates tremendous value. The best engineers, scientists, and analysts are often those who can bridge technical expertise and clear communication."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Enhanced communication",
                            description: "Clear writing prevents misunderstandings and builds stronger working relationships."
                        ),
                        BulletPoint(
                            title: "Professional credibility",
                            description: "Polished writing signals attention to detail and respect for your audience."
                        ),
                        BulletPoint(
                            title: "Leadership presence",
                            description: "Articulate writing helps establish authority and influence."
                        ),
                        BulletPoint(
                            title: "Career advancement",
                            description: "Writing skills correlate strongly with promotion rates across industries."
                        ),
                        BulletPoint(
                            title: "Thought leadership",
                            description: "Publishing insights positions you as an expert in your field."
                        )
                    ],
                    conclusion: "Investing time to improve your writing pays dividends throughout your career. Even in fields not traditionally associated with writing, communication skills often become the differentiating factor in professional advancement."
                )
            ],
            isPremium: false
        ),
        
        GuideSection(
            title: "Meditation and Creativity",
            introduction: "Meditation and mindfulness practices help writers access deeper levels of creativity, overcome blocks, and develop a more sustainable relationship with their writing process. These techniques cultivate mental qualities particularly valuable for writers.",
            subsections: [
                GuideSubsection(
                    title: "Understanding Meditation",
                    heading: "What Meditation Is (and Isn't)",
                    paragraphs: [
                        GuideParagraph(
                            text: "Meditation is fundamentally a mind-training practice, not an attempt to achieve a particular state or experience. While relaxation often occurs, the primary goal is developing awareness of your thought patterns."
                        ),
                        GuideParagraph(
                            text: "Common misconceptions include beliefs that meditation requires emptying your mind completely or achieving blissful states. In reality, noticing when your attention wanders and gently returning focus IS the practice.",
                            callout: CalloutCard(
                                text: "Meditation isn't about stopping thoughts but about changing your relationship with them.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "For writers, meditation offers a way to quiet the inner critic that often interferes with creative flow. By observing thoughts without judgment, you learn to recognize self-criticism without being derailed by it."
                        ),
                        GuideParagraph(
                            text: "Even brief meditation sessions can shift brain activity patterns in ways that enhance creative thinking. Just 5-10 minutes daily produces measurable effects on attention, emotional regulation, and cognitive flexibility."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Mindfulness Meditation",
                            description: "Paying non-judgmental attention to the present moment, typically by focusing on breath or body sensations."
                        ),
                        BulletPoint(
                            title: "Focused Attention",
                            description: "Concentrating on a single object, concept, or activity to train attention stability."
                        ),
                        BulletPoint(
                            title: "Visualization",
                            description: "Creating detailed mental imagery, especially useful for writers developing scenes or characters."
                        ),
                        BulletPoint(
                            title: "Body Scan",
                            description: "Systematically noticing sensations throughout the body, which helps reconnect mind and physical awareness."
                        ),
                        BulletPoint(
                            title: "Loving-Kindness",
                            description: "Cultivating compassion toward yourself and others, particularly valuable when facing creative challenges."
                        )
                    ],
                    conclusion: "Meditation doesn't need to be complicated or time-consuming to be effective. Consistency matters more than duration or technique. The goal isn't perfection but rather developing a more skillful relationship with your own mind."
                ),
                
                GuideSubsection(
                    title: "Creative Benefits",
                    heading: "How Meditation Enhances Writing",
                    paragraphs: [
                        GuideParagraph(
                            text: "Meditation develops precisely the mental skills that support creative writing: sustained attention, cognitive flexibility, emotional awareness, and freedom from excessive self-criticism."
                        ),
                        GuideParagraph(
                            text: "Writer's block often stems from anxiety and perfectionism rather than actual creative depletion. Regular meditation reduces activity in brain regions associated with worry and self-referential thinking.",
                            callout: CalloutCard(
                                text: "The creative state shares many similarities with the meditative state: both involve focused awareness, reduced self-consciousness, and present-moment immersion.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Research shows meditation increases activity in brain regions associated with divergent thinking—the ability to generate multiple solutions and novel connections between ideas. This cognitive mode is essential for creative breakthroughs."
                        ),
                        GuideParagraph(
                            text: "Many writers report that their best ideas arrive not while actively thinking about a problem, but during or after meditation when the mind has quieted. This phenomenon reflects how meditation facilitates access to subconscious material."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Overcoming Writer's Block",
                            description: "Meditation reduces anxiety and self-criticism that often create creative blockages."
                        ),
                        BulletPoint(
                            title: "Improved Focus",
                            description: "Regular practice strengthens your ability to maintain attention during writing sessions."
                        ),
                        BulletPoint(
                            title: "Accessing Flow State",
                            description: "Meditation cultivates the present-moment awareness characteristic of optimal creative states."
                        ),
                        BulletPoint(
                            title: "Enhanced Creativity",
                            description: "Studies show meditation increases divergent thinking and novel idea generation."
                        ),
                        BulletPoint(
                            title: "Emotional Intelligence",
                            description: "Greater awareness of emotional nuance enriches character development and emotional authenticity."
                        )
                    ],
                    conclusion: "The relationship between meditation and writing is synergistic—each practice enhances the other. Writers who meditate often find not only improved productivity and focus, but also deeper access to their authentic voice and creative intuition."
                ),
                
                GuideSubsection(
                    title: "Writer's Meditation Practices",
                    heading: "Simple Techniques to Try Today",
                    paragraphs: [
                        GuideParagraph(
                            text: "These brief practices are specifically designed for writers and can be integrated into your creative routine without extensive training or time commitment. Even 5-10 minutes daily yields noticeable benefits."
                        ),
                        GuideParagraph(
                            text: "Many writers find that a short meditation immediately before writing serves as an effective transition ritual, signaling to the brain that it's time to enter creative mode. This helps overcome resistance and prime the mind for flow.",
                            callout: CalloutCard(
                                text: "Before starting to write, take three full breaths. On the exhale of the third breath, begin writing. This micro-meditation creates a clean transition into creative work.",
                                type: .tip
                            )
                        ),
                        GuideParagraph(
                            text: "When stuck on a particular character or scene, try embodiment meditation. Close your eyes and imagine fully becoming your character—how they move, perceive, and feel. This bypasses analytical thinking and accesses intuitive understanding."
                        ),
                        GuideParagraph(
                            text: "For editing, try a mindful reading practice. Read your work aloud very slowly, paying full attention to each word without judgment. This heightened awareness often reveals opportunities for refinement that analytical reading misses."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Three-Breath Reset",
                            description: "Between writing sessions, take three conscious breaths, completely releasing tension on each exhale. This micro-practice refreshes attention."
                        ),
                        BulletPoint(
                            title: "Character Embodiment",
                            description: "Imagine fully becoming your character. Notice their posture, emotional state, and how they perceive their environment."
                        ),
                        BulletPoint(
                            title: "Sensory Awareness",
                            description: "For 5 minutes, focus entirely on one sense. Notice sounds, textures, or visual details you normally overlook. Use these observations in your writing."
                        ),
                        BulletPoint(
                            title: "Word Meditation",
                            description: "Choose a single word relevant to your project. Repeat it silently for 3-5 minutes, allowing associated images and ideas to arise naturally."
                        ),
                        BulletPoint(
                            title: "Loving-Kindness for Your Work",
                            description: "Direct compassion toward your writing project, especially if feeling frustrated or critical. Replace judgment with curiosity."
                        )
                    ],
                    conclusion: "The goal of these practices isn't achieving a particular state, but rather cultivating qualities that support your writing: presence, compassion, curiosity, and receptivity. Experiment with different approaches to discover what most effectively enhances your creative process."
                ),
                
                // New premium subsection 1
                GuideSubsection(
                    title: "Flow State Mastery",
                    heading: "Advanced Techniques for Entering the Creative Zone",
                    paragraphs: [
                        GuideParagraph(
                            text: "Flow state—often called 'being in the zone'—is a psychological state where you're fully immersed in an activity, experiencing deep enjoyment and creativity. For writers, it represents optimal creative functioning."
                        ),
                        GuideParagraph(
                            text: "While flow sometimes occurs spontaneously, you can deliberately create conditions that make it more likely. Understanding the neuroscience behind flow states helps you recognize and reproduce this valuable mental state.",
                            callout: CalloutCard(
                                text: "In flow, the prefrontal cortex (responsible for self-criticism) becomes less active, allowing ideas to flow without the internal editor interrupting.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Flow requires a balance between challenge and skill. When the task is too difficult, anxiety blocks creativity; when it's too easy, boredom prevents engagement. Setting appropriate challenges for your current skill level creates the sweet spot for flow."
                        ),
                        GuideParagraph(
                            text: "Advanced writers can trigger flow states more quickly by developing personalized pre-writing rituals that signal to the brain that it's time to create. These might include specific music, scents, locations, or physical movements."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Clear Goals",
                            description: "Set specific intentions for each writing session, focusing on process rather than outcome."
                        ),
                        BulletPoint(
                            title: "Immediate Feedback",
                            description: "Create systems to gauge your progress during writing, not just after completing a draft."
                        ),
                        BulletPoint(
                            title: "Distraction Elimination",
                            description: "Use specialized tools and techniques to create a focused environment that supports deep concentration."
                        ),
                        BulletPoint(
                            title: "Challenge Calibration",
                            description: "Continuously adjust the difficulty of your writing tasks to maintain the optimal challenge-skill balance."
                        ),
                        BulletPoint(
                            title: "Time Distortion",
                            description: "Learn to recognize when you've entered flow by noticing how your perception of time changes."
                        )
                    ],
                    conclusion: "Flow state isn't just about productivity—it's about experiencing writing as intrinsically rewarding. Writers who master flow techniques often report greater satisfaction, more original work, and a deeper connection to their creative process.",
                    isPremium: true
                ),
                
                // New premium subsection 2
                GuideSubsection(
                    title: "Creativity Visualization",
                    heading: "Advanced Imagery Techniques for Writers",
                    paragraphs: [
                        GuideParagraph(
                            text: "Visualization—the deliberate creation of detailed mental imagery—is a powerful technique that world-class athletes, performers, and creatives use to enhance performance. For writers, it offers unique advantages."
                        ),
                        GuideParagraph(
                            text: "The neural pathways activated during visualization significantly overlap with those used during actual writing. This means visualization serves as mental rehearsal, strengthening neural connections even when you're not physically writing.",
                            callout: CalloutCard(
                                text: "Research shows that visualization activates the same brain regions as actually performing the visualized activity, creating similar neural growth.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Scene visualization allows you to fully inhabit fictional environments and characters before attempting to capture them in words. The richness of pre-visualized scenes often translates to more vivid, sensory-rich prose."
                        ),
                        GuideParagraph(
                            text: "Success visualization helps overcome impostor syndrome and creative anxiety. By regularly visualizing yourself writing well, completing projects, and achieving your goals, you build confidence and reduce resistance."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Character Embodiment",
                            description: "Mentally 'become' your character, experiencing their emotions, physical sensations, and thought patterns."
                        ),
                        BulletPoint(
                            title: "Scene Immersion",
                            description: "Visualize settings with all five senses before writing, noticing details you might otherwise overlook."
                        ),
                        BulletPoint(
                            title: "Process Visualization",
                            description: "Imagine yourself writing with ease, joy, and focus, building neural pathways associated with positive writing experiences."
                        ),
                        BulletPoint(
                            title: "Outcome Visualization",
                            description: "See yourself completing your project and experience the satisfaction of achievement."
                        ),
                        BulletPoint(
                            title: "Obstacle Navigation",
                            description: "Visualize successfully overcoming specific writing challenges you anticipate encountering."
                        )
                    ],
                    conclusion: "Visualization isn't just a supplementary technique—for many accomplished writers, it becomes an integral part of the creative process. By developing this skill, you create a bridge between your conscious intentions and the deeper creative resources of your subconscious mind.",
                    isPremium: true
                ),
                
                // New premium subsection 3
                GuideSubsection(
                    title: "Meditation for Writer's Block",
                    heading: "Specialized Techniques for Creative Obstacles",
                    paragraphs: [
                        GuideParagraph(
                            text: "Writer's block—that frustrating inability to generate ideas or words—isn't a single condition but several distinct issues with different causes. Specialized meditation techniques can address the specific underlying problem."
                        ),
                        GuideParagraph(
                            text: "The inner critic block stems from excessive self-judgment. Loving-kindness meditation directed at yourself and your work can counter the harsh inner voice that stifles creativity.",
                            callout: CalloutCard(
                                text: "Start by noticing the tone of your inner critic. Is it familiar? Many writers discover they've internalized a critical voice from their past that can be acknowledged and gently released.",
                                type: .tip
                            )
                        ),
                        GuideParagraph(
                            text: "Perfectionism block prevents starting or sharing work until it's 'perfect.' Equanimity meditation helps develop a balanced perspective on your writing, seeing both strengths and weaknesses without overidentifying with either."
                        ),
                        GuideParagraph(
                            text: "Depletion block occurs when your creative well runs dry. Open awareness meditation, where you rest attention on whatever emerges in consciousness without following any particular thread, replenishes creative energy by allowing spontaneous connections to form."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Inner Critic Dialogue",
                            description: "A meditation that creates space between yourself and critical thoughts, allowing you to respond rather than react."
                        ),
                        BulletPoint(
                            title: "Acceptance Practice",
                            description: "Develop comfort with imperfection through meditations that embrace the full range of writing experiences."
                        ),
                        BulletPoint(
                            title: "Creative Receptivity",
                            description: "Open-monitoring meditation that cultivates a receptive state where ideas can arise spontaneously."
                        ),
                        BulletPoint(
                            title: "Fear Release",
                            description: "Techniques for recognizing and releasing the subtle fears that often underlie creative blocks."
                        ),
                        BulletPoint(
                            title: "Playfulness Restoration",
                            description: "Meditative approaches that reconnect you with curiosity, experimentation, and creative play."
                        )
                    ],
                    conclusion: "Writer's block isn't a failure of talent or discipline but often a signal that certain mental and emotional needs require attention. These meditation practices address those deeper needs, restoring not just productivity but the essential joy and meaning in your writing process.",
                    isPremium: true
                )
            ],
            isPremium: false
        ),
        
        GuideSection(
            title: "Joy In The Doing",
            introduction: "Learn to find joy in the creative process itself, not just the final result. Discover how embracing the journey can transform your creative practice and build sustainable creative habits.",
            subsections: [
                GuideSubsection(
                    title: "Embracing the Process",
                    heading: "Finding Joy in the Creative Journey",
                    paragraphs: [
                        GuideParagraph(
                            text: "In our results-driven world, it's easy to focus solely on the final product. But the most fulfilling creative experiences come from embracing the journey itself. When we learn to find joy in the process, we unlock a deeper, more sustainable form of creativity."
                        ),
                        GuideParagraph(
                            text: "Shift your focus from what you're creating to how you're creating. The process itself becomes the reward, leading to more authentic and fulfilling creative work.",
                            callout: CalloutCard(
                                text: "The journey is the destination. When we focus on the process, every moment becomes meaningful.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Be fully present in each moment of your creative practice. Notice the sensations, thoughts, and emotions that arise during the creative process. This mindful awareness transforms routine activities into meaningful experiences."
                        ),
                        GuideParagraph(
                            text: "Find joy in the small moments of your creative practice. The first stroke of a brush, the opening of a new document, the moment of inspiration—these are the building blocks of a fulfilling creative life."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Set Process-Based Goals",
                            description: "Instead of focusing on outcomes, set goals around your creative process. For example, 'I will write for 30 minutes each day' rather than 'I will finish a novel.'"
                        ),
                        BulletPoint(
                            title: "Practice Mindful Creation",
                            description: "Bring awareness to each step of your creative process. Notice the feeling of your pen on paper, the sound of your keyboard, or the texture of your materials."
                        ),
                        BulletPoint(
                            title: "Celebrate Small Moments",
                            description: "Find joy in the small moments of your creative practice. The first stroke of a brush, the opening of a new document, the moment of inspiration."
                        ),
                        BulletPoint(
                            title: "Reflect on Your Process",
                            description: "What aspects of your creative process bring you the most joy? How can you shift your focus from outcomes to the process itself?"
                        )
                    ],
                    conclusion: "When you learn to find joy in the process, creativity becomes a sustainable practice rather than a means to an end. The journey itself becomes the reward, leading to deeper fulfillment and more authentic creative work."
                ),
                
                GuideSubsection(
                    title: "Finding Your Creative Flow",
                    heading: "Entering the Zone of Effortless Creation",
                    paragraphs: [
                        GuideParagraph(
                            text: "Creative flow is that magical state where time seems to disappear and creativity flows effortlessly. It's not about waiting for inspiration to strike, but about creating the conditions that allow flow to emerge naturally."
                        ),
                        GuideParagraph(
                            text: "Flow states occur when challenge and skill are perfectly balanced. Too much challenge creates anxiety, while too little creates boredom. Finding your sweet spot requires experimentation and self-awareness.",
                            callout: CalloutCard(
                                text: "Flow isn't about being in the zone—it's about creating the zone through intentional practice and preparation.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Your environment plays a crucial role in facilitating flow. Create a space that supports your creative process, whether that's a quiet corner, a bustling café, or a dedicated studio. The key is consistency and intentionality."
                        ),
                        GuideParagraph(
                            text: "Flow states are fragile and easily disrupted. Minimize interruptions, set clear boundaries, and communicate your creative time to others. Protect your flow time as you would any other important appointment."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Create Flow Triggers",
                            description: "Develop consistent rituals that signal to your brain it's time to enter creative mode—specific music, scents, or physical movements."
                        ),
                        BulletPoint(
                            title: "Balance Challenge and Skill",
                            description: "Choose projects that stretch your abilities without overwhelming them. Growth happens at the edge of your comfort zone."
                        ),
                        BulletPoint(
                            title: "Eliminate Distractions",
                            description: "Create an environment that supports deep work. Turn off notifications, close unnecessary tabs, and set clear boundaries."
                        ),
                        BulletPoint(
                            title: "Trust the Process",
                            description: "Don't force flow—create the conditions for it to emerge. Sometimes the best way to find flow is to start working and let it find you."
                        )
                    ],
                    conclusion: "Flow states are not reserved for the gifted few—they're available to anyone who creates the right conditions. By understanding and cultivating flow, you can access deeper levels of creativity and find greater joy in your creative practice."
                ),
                
                GuideSubsection(
                    title: "Mindful Creation",
                    heading: "Bringing Awareness to Your Creative Practice",
                    paragraphs: [
                        GuideParagraph(
                            text: "Mindful creation is about bringing full awareness to your creative process. It's the practice of being present with your thoughts, emotions, and physical sensations as you create, rather than operating on autopilot."
                        ),
                        GuideParagraph(
                            text: "When you create mindfully, you become an observer of your own creative process. You notice patterns, preferences, and obstacles with greater clarity, leading to more intentional and effective creative work.",
                            callout: CalloutCard(
                                text: "Mindfulness in creativity isn't about being perfect—it's about being present with whatever arises during the creative process.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Mindful creation helps you recognize and work with creative resistance rather than fighting against it. When you observe resistance with curiosity rather than judgment, it often dissolves or transforms into creative energy."
                        ),
                        GuideParagraph(
                            text: "The practice of mindful creation extends beyond your formal creative sessions. It includes being aware of how daily experiences, emotions, and interactions influence your creative work and feed your imagination."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Start with Awareness",
                            description: "Begin each creative session by checking in with yourself. How are you feeling? What's on your mind? What do you need right now?"
                        ),
                        BulletPoint(
                            title: "Observe Without Judgment",
                            description: "Notice your thoughts, emotions, and physical sensations during the creative process without trying to change them."
                        ),
                        BulletPoint(
                            title: "Embrace Imperfection",
                            description: "Let go of the need for perfection and embrace the messiness of the creative process. Every creation is an experiment."
                        ),
                        BulletPoint(
                            title: "Practice Creative Meditation",
                            description: "Set aside time to simply observe your creative thoughts without acting on them. This builds awareness and reduces creative pressure."
                        )
                    ],
                    conclusion: "Mindful creation transforms your relationship with creativity from something you do to something you are. By bringing awareness to your creative process, you develop a deeper understanding of yourself and your creative potential."
                ),
                
                GuideSubsection(
                    title: "Building Sustainable Practices",
                    heading: "Creating Lasting Creative Habits",
                    paragraphs: [
                        GuideParagraph(
                            text: "Sustainable creative practices are those that nourish rather than deplete you. They're built on understanding your natural rhythms, respecting your limits, and creating systems that support long-term creative growth."
                        ),
                        GuideParagraph(
                            text: "The most sustainable creative practices are those that align with your natural energy patterns. Some people are morning creators, others find their peak in the evening. Honor your natural rhythms rather than fighting against them.",
                            callout: CalloutCard(
                                text: "Sustainability in creativity isn't about consistency—it's about creating practices that can weather the ups and downs of life and creative energy.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Sustainable practices include built-in flexibility. Life happens, energy fluctuates, and circumstances change. Your creative practice should be able to adapt without falling apart completely."
                        ),
                        GuideParagraph(
                            text: "The goal is to create a creative practice that feels like coming home—something you look forward to rather than something you have to force yourself to do. This requires patience, experimentation, and self-compassion."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Start Small and Build Gradually",
                            description: "Begin with practices so small they feel almost effortless, then gradually increase as your habit strengthens."
                        ),
                        BulletPoint(
                            title: "Create Supportive Systems",
                            description: "Design your environment and routines to make creative work easier and more enjoyable."
                        ),
                        BulletPoint(
                            title: "Build in Flexibility",
                            description: "Create practices that can adapt to changing circumstances rather than requiring rigid adherence."
                        ),
                        BulletPoint(
                            title: "Practice Self-Compassion",
                            description: "Be kind to yourself when you miss sessions or struggle. Creative practice is a journey, not a destination."
                        ),
                        BulletPoint(
                            title: "Connect with Community",
                            description: "Find or create communities of fellow creators who can support and inspire your practice."
                        )
                    ],
                    conclusion: "Sustainable creative practices are built on self-knowledge, flexibility, and compassion. When you create practices that honor your natural rhythms and support your wellbeing, creativity becomes a source of joy rather than stress."
                )
            ],
            isPremium: false
        ),
        
        GuideSection(
            title: "Advanced Fiction Techniques",
            introduction: "While Fiction Fundamentals covers the essential building blocks of storytelling, these advanced techniques will help you elevate your fiction to new levels of complexity, impact, and artistry. These approaches are used by accomplished authors to create sophisticated, memorable work.",
            subsections: [
                GuideSubsection(
                    title: "Nonlinear Narratives",
                    heading: "Mastering Complex Timeline Structures",
                    paragraphs: [
                        GuideParagraph(
                            text: "Nonlinear storytelling—presenting events out of chronological order—can create powerful effects when used purposefully. These techniques offer fresh ways to explore character, increase tension, and highlight thematic connections."
                        ),
                        GuideParagraph(
                            text: "A well-designed nonlinear structure isn't merely decorative but reveals information strategically, controlling what readers know and when they know it. This creates opportunities for surprise, revelation, and emotional impact.",
                            callout: CalloutCard(
                                text: "Nonlinear structures work best when there's a meaningful reason for the fragmentation. The form should reflect and enhance your story's deeper content.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Flashbacks reveal past events that contextualize current action. They work best when triggered naturally by present moments and when they create dramatic irony—where readers understand connections that characters don't yet see."
                        ),
                        GuideParagraph(
                            text: "Flash-forwards (prolepsis) create anticipation by showing future events before they occur in the story's primary timeline. This technique can build tension by establishing inevitable outcomes while leaving the how and why uncertain."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Timeline Mapping",
                            description: "Create visual representations of your story's actual chronology to maintain consistency across a fragmented narrative."
                        ),
                        BulletPoint(
                            title: "Transition Design",
                            description: "Craft clear signals when shifting between timeframes using tense changes, visual breaks, or recurring motifs."
                        ),
                        BulletPoint(
                            title: "Pattern Building",
                            description: "Develop meaningful connections between nonsequential scenes through echoing imagery, dialogue, or situations."
                        ),
                        BulletPoint(
                            title: "Character Anchoring",
                            description: "Use consistent character viewpoints to help readers maintain orientation across timeline shifts."
                        ),
                        BulletPoint(
                            title: "Information Control",
                            description: "Strategically reveal information across different timeframes to create mystery, suspense, or emotional payoffs."
                        )
                    ],
                    conclusion: "Nonlinear narratives require more from readers but can deliver uniquely satisfying experiences. When readers piece together the fragmented timeline, they become active participants in constructing the story, creating deeper engagement and more powerful revelations.",
                    isPremium: true
                ),
                
                GuideSubsection(
                    title: "Subtext and Implication",
                    heading: "Writing Between the Lines",
                    paragraphs: [
                        GuideParagraph(
                            text: "Subtext—the unspoken meaning beneath the surface of dialogue and action—creates depth, authenticity, and emotional complexity. Beginning writers often state everything explicitly; advanced writers harness the power of what remains unsaid."
                        ),
                        GuideParagraph(
                            text: "The 'iceberg theory' popularized by Hemingway suggests that the visible text should be just the tip, with deeper meanings operating below the surface. Readers engage more deeply when they must collaborate in creating meaning.",
                            callout: CalloutCard(
                                text: "\"Trust the reader. Not everything needs to be explained. If you really know something, and breathe life into it, they'll know it too.\" —Esther Freud",
                                type: .quote
                            )
                        ),
                        GuideParagraph(
                            text: "In dialogue, subtext emerges when characters speak indirectly about their true concerns or desires. What characters avoid saying often reveals more than what they articulate, especially in emotionally charged situations."
                        ),
                        GuideParagraph(
                            text: "Descriptive subtext uses carefully selected details to imply psychological states without naming emotions directly. A character's interactions with their environment can reveal their inner landscape more authentically than explicit description."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Conflicting Messages",
                            description: "Create tension between what characters say and what their actions, body language, or tone reveal."
                        ),
                        BulletPoint(
                            title: "Strategic Omission",
                            description: "Deliberately leave gaps that readers must fill, particularly in emotionally significant moments."
                        ),
                        BulletPoint(
                            title: "Symbolic Objects",
                            description: "Use recurring items or settings that accumulate emotional significance throughout the narrative."
                        ),
                        BulletPoint(
                            title: "Cultural Context",
                            description: "Leverage shared social understandings that add layers of meaning to interactions between characters."
                        ),
                        BulletPoint(
                            title: "Juxtaposition",
                            description: "Place contrasting scenes or details near each other to imply connections without stating them directly."
                        )
                    ],
                    conclusion: "Mastering subtext transforms good writing into great writing. When readers discover meaning beneath the surface—when they feel the emotional truth of a scene without being told what to feel—they experience the unique pleasure of literary discovery.",
                    isPremium: true
                ),
                
                GuideSubsection(
                    title: "Voice and Style Development",
                    heading: "Finding Your Distinctive Literary Fingerprint",
                    paragraphs: [
                        GuideParagraph(
                            text: "Literary voice—that distinctive quality that makes writing immediately recognizable as yours—emerges from the intersection of vocabulary, syntax, rhythm, tone, and worldview. It's the most personal and powerful element of advanced writing."
                        ),
                        GuideParagraph(
                            text: "Voice isn't something you invent but rather discover through consistent practice and deep attention to your natural patterns and preoccupations. Your authentic voice reflects the unique way you perceive and process the world.",
                            callout: CalloutCard(
                                text: "Don't worry about your voice sounding like other writers you admire. Their influence becomes part of your unique synthesis rather than overwhelming your individuality.",
                                type: .tip
                            )
                        ),
                        GuideParagraph(
                            text: "Rhythm in prose operates similarly to music, creating patterns that evoke emotional responses. Sentence length variation, punctuation choices, and paragraph structure all contribute to your prose's distinctive cadence."
                        ),
                        GuideParagraph(
                            text: "Consistency matters more than perfection. Developing a voice doesn't mean every sentence must be brilliant, but rather that your writing consistently embodies your particular sensibility and linguistic patterns."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Constraint Exercises",
                            description: "Experiment with deliberate limitations (like avoiding certain words or using specific structures) to discover fresh aspects of your voice."
                        ),
                        BulletPoint(
                            title: "Rhythm Analysis",
                            description: "Read your work aloud to identify your natural patterns and deliberately vary them for different effects."
                        ),
                        BulletPoint(
                            title: "Perspective Shifts",
                            description: "Write the same scene from different viewpoints to understand how your voice adapts while maintaining its core qualities."
                        ),
                        BulletPoint(
                            title: "Imitation and Integration",
                            description: "Temporarily adopt elements from writers you admire, then blend these influences with your natural tendencies."
                        ),
                        BulletPoint(
                            title: "Psychic Distance",
                            description: "Practice moving between intimate interior perspective and more distant narration while maintaining voice consistency."
                        )
                    ],
                    conclusion: "Developing your voice isn't about finding a single 'correct' way to write, but rather about becoming increasingly fluent in your own literary language. As your voice matures, it becomes both more distinctly yours and more flexible—able to serve different stories while remaining recognizably unique.",
                    isPremium: true
                ),
                
                GuideSubsection(
                    title: "Experimental Techniques",
                    heading: "Breaking Conventions with Purpose",
                    paragraphs: [
                        GuideParagraph(
                            text: "Experimental fiction deliberately challenges traditional narrative conventions to create new forms of meaning and reader experience. These techniques can revitalize your writing and open possibilities beyond conventional storytelling."
                        ),
                        GuideParagraph(
                            text: "Effective experimentation isn't random but purposeful—each unconventional choice should serve the story's deeper aims. The most successful experimental works break rules to enhance meaning rather than for mere novelty.",
                            callout: CalloutCard(
                                text: "Experimentation works best when you thoroughly understand the conventions you're breaking. Master traditional techniques before subverting them.",
                                type: .warning
                            )
                        ),
                        GuideParagraph(
                            text: "Form and content should align in experimental work. The unconventional structure should reflect and enhance your thematic concerns—for example, a fragmented narrative might express a character's disjointed mental state."
                        ),
                        GuideParagraph(
                            text: "While experimenting, maintain enough familiar elements to give readers something to orient themselves. Even the most innovative works typically retain some conventional aspects (character, conflict, change) to remain accessible."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Unconventional Viewpoints",
                            description: "Narrate from perspectives rarely used: objects, collective consciousness, future or unborn characters, or non-human entities."
                        ),
                        BulletPoint(
                            title: "Hybrid Forms",
                            description: "Blend fiction with other forms like academic writing, lists, instruction manuals, or multi-media elements."
                        ),
                        BulletPoint(
                            title: "Alternative Structures",
                            description: "Organize narratives around patterns other than chronology: alphabetically, spatially, associatively, or using mathematical sequences."
                        ),
                        BulletPoint(
                            title: "Typographical Play",
                            description: "Use visual elements of text—spacing, font variations, layout—to create additional layers of meaning."
                        ),
                        BulletPoint(
                            title: "Constraint-Based Writing",
                            description: "Create deliberate limitations (like avoiding certain letters or following mathematical patterns) that generate unexpected creative directions."
                        )
                    ],
                    conclusion: "Experimental techniques aren't just for avant-garde literary fiction—elements of these approaches can enliven any genre. The goal isn't experimentation for its own sake, but finding fresh ways to express your unique vision and create memorable, impactful reading experiences.",
                    isPremium: true
                ),
                
                // Adding a new non-premium subsection
                GuideSubsection(
                    title: "Advanced Character Arcs",
                    heading: "Creating Complex Character Transformations",
                    paragraphs: [
                        GuideParagraph(
                            text: "Character arcs represent the internal journey of transformation that parallels external plot events. While beginning writers often focus on simple changes, advanced character arcs incorporate nuance, ambiguity, and psychological depth."
                        ),
                        GuideParagraph(
                            text: "A sophisticated character arc balances change and consistency. Characters should transform meaningfully while maintaining a core identity that makes them recognizable throughout the story.",
                            callout: CalloutCard(
                                text: "Complex characters don't change in straight lines; they evolve through setbacks, resistance, and moments of breakthrough that mirror real human development.",
                                type: .insight
                            )
                        ),
                        GuideParagraph(
                            text: "Multi-layered arcs involve several dimensions of change happening simultaneously—perhaps a character is gaining confidence professionally while confronting personal flaws or reconsidering their fundamental worldview."
                        ),
                        GuideParagraph(
                            text: "Character transformation emerges naturally from a combination of inner qualities and outer pressures. The most effective arcs arise when a character's specific strengths and weaknesses interact with particular challenges that force growth."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Transformative Moments",
                            description: "Create pivotal scenes where characters must confront their limitations or make choices that reveal their evolution."
                        ),
                        BulletPoint(
                            title: "Gradual vs. Sudden Change",
                            description: "Balance incremental development with breakthrough moments where long-building tensions lead to sudden realizations."
                        ),
                        BulletPoint(
                            title: "Psychological Consistency",
                            description: "Ensure character transformations respect established psychological traits rather than serving plot convenience."
                        ),
                        BulletPoint(
                            title: "False Starts and Relapses",
                            description: "Incorporate moments where characters attempt change but fall back into old patterns before truly evolving."
                        ),
                        BulletPoint(
                            title: "Silent Evolution",
                            description: "Allow some character development to happen beneath the surface, revealed through subtle shifts in behavior rather than explicit statements."
                        )
                    ],
                    conclusion: "The most memorable characters don't simply change from one state to another; they evolve in complex, sometimes contradictory ways that reflect the messiness of real human growth. The hallmark of advanced character development is transformation that feels both surprising and inevitable."
                ),
                
                // Adding another non-premium subsection
                GuideSubsection(
                    title: "Worldbuilding Fundamentals",
                    heading: "Creating Believable Story Worlds",
                    paragraphs: [
                        GuideParagraph(
                            text: "Worldbuilding extends beyond creating fantastical realms—it applies to any fiction that establishes a coherent setting with its own rules, customs, and atmosphere. From historical fiction to contemporary realism, all stories benefit from intentional world construction."
                        ),
                        GuideParagraph(
                            text: "The most effective story worlds operate on multiple levels simultaneously: physical environments, social structures, cultural values, economic systems, and philosophical underpinnings that shape how characters understand their reality.",
                            callout: CalloutCard(
                                text: "Show your world primarily through how characters interact with it rather than through exposition. What they notice, ignore, or take for granted reveals volumes.",
                                type: .tip
                            )
                        ),
                        GuideParagraph(
                            text: "Consistency creates believability. Develop clear rules for how your world functions, then maintain those principles throughout your story. This internal logic helps readers suspend disbelief, even for fantastical elements."
                        ),
                        GuideParagraph(
                            text: "Lived-in worlds feel authentic. Think about how environments show signs of history and use—the worn steps of an ancient temple, graffiti in urban alleyways, or family mementos collected over generations."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Cultural Depth",
                            description: "Develop traditions, values, and social norms that influence how characters behave and interpret events."
                        ),
                        BulletPoint(
                            title: "Environmental Logic",
                            description: "Consider how geography, climate, and natural resources shape economies, architecture, and daily life."
                        ),
                        BulletPoint(
                            title: "Power Structures",
                            description: "Define who holds authority, how they maintain it, and how different social groups relate to each other."
                        ),
                        BulletPoint(
                            title: "Worldview Integration",
                            description: "Incorporate belief systems and philosophical perspectives that influence how characters understand themselves and their world."
                        ),
                        BulletPoint(
                            title: "Technological Consistency",
                            description: "Ensure tools, weapons, transportation, and communication methods make sense within your world's development level."
                        )
                    ],
                    conclusion: "The most immersive story worlds aren't just backdrops but active elements that shape plot and character. By creating environments with depth, history, and internal consistency, you invite readers to fully inhabit the reality you've created."
                ),
                
                // Adding a new premium subsection
                GuideSubsection(
                    title: "Advanced Dialogue Techniques",
                    heading: "Creating Conversations That Resonate",
                    paragraphs: [
                        GuideParagraph(
                            text: "Masterful dialogue transcends mere information exchange to reveal character, advance plot, build tension, and create emotional impact—often simultaneously. The best fictional conversations work on multiple levels at once."
                        ),
                        GuideParagraph(
                            text: "Dialogue rhythm varies deliberately with character and situation. Stressed characters might speak in clipped sentences, while thoughtful ones use more complex structures. This musicality of speech creates both authenticity and emotional resonance.",
                            callout: CalloutCard(
                                text: "Each character's dialogue should be so distinctive that readers could identify who's speaking even without dialogue tags.",
                                type: .tip
                            )
                        ),
                        GuideParagraph(
                            text: "Power dynamics manifest in conversation through subtle cues: interruptions, topic control, question patterns, and speech volume. These linguistic patterns reveal relationships more effectively than explicit description."
                        ),
                        GuideParagraph(
                            text: "Cultural and historical context shapes how characters communicate. Research speech patterns, idioms, taboo subjects, formality levels, and conversational rituals specific to your story's setting to create authentic dialogue."
                        )
                    ],
                    bulletPoints: [
                        BulletPoint(
                            title: "Dialogue Compression",
                            description: "Remove unnecessary exchanges and mundane pleasantries while preserving natural speech rhythms."
                        ),
                        BulletPoint(
                            title: "Oblique Responses",
                            description: "Characters rarely answer directly when uncomfortable—they deflect, change subjects, or answer different questions than asked."
                        ),
                        BulletPoint(
                            title: "Conversation Layers",
                            description: "Create exchanges where the literal topic differs from the underlying emotional conversation."
                        ),
                        BulletPoint(
                            title: "Strategic Silence",
                            description: "Use what remains unsaid—pauses, interruptions, and deliberate omissions—to create tension and reveal character."
                        ),
                        BulletPoint(
                            title: "Dialogue as Action",
                            description: "Treat conversation as a form of action where characters pursue goals, encounter obstacles, and undergo changes."
                        )
                    ],
                    conclusion: "Truly effective dialogue feels effortless to the reader while performing multiple narrative functions. By mastering advanced dialogue techniques, you create conversations that reveal character depth, advance story, and resonate emotionally long after reading.",
                    isPremium: true
                )
            ],
            isPremium: false
        )
    ]
}
