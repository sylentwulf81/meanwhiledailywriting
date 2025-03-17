//
//  SeedData.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/27/25.
//

// TODO: Seed data / Preview Mode should preserve any previous user data if there was any, then restore it once toggled off.

import Foundation

struct SeedData {
    static let previewModeBackupKey = "previewModeBackup"
    private static let localGenerator = LocalPromptGenerator.shared
    
    static func getRandomPrompt() async -> String {
        // Use the Lynchian genre for seed data since it matches the style of our old promptArray
        return await localGenerator.generatePrompt(for: .lynchian)
    }
    
    static func backupUserData(entries: [WritingEntry]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(entries)
            UserDefaults.standard.set(data, forKey: previewModeBackupKey)
        } catch {
            print("Error backing up user data: \(error)")
        }
    }
    
    static func restoreUserData() -> [WritingEntry]? {
        guard let data = UserDefaults.standard.data(forKey: previewModeBackupKey) else { return nil }
        do {
            let decoder = JSONDecoder()
            let entries = try decoder.decode([WritingEntry].self, from: data)
            return entries
        } catch {
            print("Error restoring user data: \(error)")
            return nil
        }
    }
    
    static func loadSeedEntries(into viewModel: WritingViewModel) async {
        // Backup existing user data before clearing
        await backupUserData(entries: viewModel.entries)
        
        // Make sure preview mode flags are enabled
        await MainActor.run {
            UserDefaults.standard.set(true, forKey: "isPreviewMode")
            UserDefaults.standard.set(true, forKey: "isPreviewModeEnabled")
        }
        
        // Clear existing entries
        await viewModel.clearEntries()
        
        // Reset any existing streak/milestone data
        HabitsManager.shared.resetAllData()
        
        // Define writing dates with realistic patterns (some missed days)
        // Starting 21 days ago, with a few missed days (around day 7, 12, and 19)
        let calendar = Calendar.current
        let today = Date()
        
        // Create a 21-day writing pattern with some missed days
        var writingDays: [Bool] = [
            true, true, true, true, true,  // Days 1-5: wrote every day
            true, false, true, true, true, // Days 6-10: missed day 7
            true, false, true, true, true, // Days 11-15: missed day 12
            true, true, false, true, true  // Days 16-20: missed day 18
        ]
        
        // Write entry for today (day 21)
        let todayEntry = true
        writingDays.append(todayEntry)
        
        // Calculate total writing days
        let totalWritingDays = writingDays.filter { $0 }.count
        
        // Add entries for each day where writing occurred
        for dayOffset in 0..<writingDays.count {
            let dayIndex = writingDays.count - 1 - dayOffset // Reverse so we start from oldest
            let wrote = writingDays[dayIndex]
            
            if wrote {
                let entryDate = calendar.date(byAdding: .day, value: -(writingDays.count - 1 - dayIndex), to: today)!
                
                // Determine if this should be a favorite (make about 20% of entries favorites)
                let isFavorite = dayIndex % 5 == 0
                
                // Determine if this should be a storyteller entry (make about 30% of entries storyteller)
                let isStoryteller = dayIndex % 3 == 0
                
                let writingMode = isStoryteller ? WritingEntry.WritingMode.storyteller : WritingEntry.WritingMode.dailyHabit
                let modeString = writingMode.rawValue
                
                // Create content for this day
                let (content, prompt) = await seedContent(for: dayIndex)
                
                // Add entry
                await viewModel.addEntryWithCustomDate(
                    prompt: prompt,
                    content: content,
                    date: entryDate,
                    isFavorite: isFavorite,
                    mode: modeString
                )
                
                // Record this day in HabitsManager if it's a daily habit entry
                if writingMode == .dailyHabit {
                    recordWritingDay(entryDate)
                }
            }
        }
        
        // Setup habit manager data
        setupHabitsData(totalWritingDays: totalWritingDays, today: today)
        
        // Setup achievements
        setupAchievements()
        
        // Ensure the entries are properly refreshed in the viewModel
        await MainActor.run {
            viewModel.refreshEntries()
        }
        
        // Debug logging to verify entries were loaded
        print("✅ Loaded \(await viewModel.entries.count) seed entries")
    }
    
    private static func recordWritingDay(_ date: Date) {
        // Calculate string representation for the date
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let dateString = dateFormatter.string(from: date)
        
        // Get existing written dates
        var dateStrings = UserDefaults.standard.stringArray(forKey: "writtenDates") ?? []
        
        // Add this date if not already present
        if !dateStrings.contains(dateString) {
            dateStrings.append(dateString)
            UserDefaults.standard.set(dateStrings, forKey: "writtenDates")
        }
    }
    
    private static func setupHabitsData(totalWritingDays: Int, today: Date) {
        // Set current streak to 3 (last 3 days in a row)
        UserDefaults.standard.set(3, forKey: "currentStreak")
        
        // Set longest streak to 5 (from the first 5 days)
        UserDefaults.standard.set(5, forKey: "longestStreak")
        
        // Set lifetime writing days
        UserDefaults.standard.set(totalWritingDays, forKey: "lifetimeWritingDays")
        
        // Set last writing date to today
        UserDefaults.standard.set(Calendar.current.startOfDay(for: today), forKey: "lastWritingDate")
        
        // Notify views to refresh
        NotificationCenter.default.post(name: Notification.Name("HabitsDataReset"), object: nil)
    }
    
    private static func setupAchievements() {
        // Unlock some special achievements
        var achievements = Set<String>()
        
        // Add early bird, night owl, and weekend warrior achievements
        achievements.insert("early_bird")
        achievements.insert("night_owl")
        achievements.insert("weekend_warrior")
        
        // Save to UserDefaults
        UserDefaults.standard.set(Array(achievements), forKey: "unlockedAchievements")
        
        // Setup writing insights data
        setupWritingInsights()
    }
    
    private static func setupWritingInsights() {
        // Clear any existing sessions
        WritingInsightsManager.shared.clearData()
        
        // Create writing sessions data that aligns with our seed entries
        let calendar = Calendar.current
        let today = Date()
        
        // Add sessions for the past week (with variety in times and word counts)
        let sessions: [(dayOffset: Int, wordCount: Int, minutes: Int, hour: Int)] = [
            // Format: (days ago, word count, session duration in minutes, hour of day)
            (0, 350, 25, 21),  // Today, evening
            (1, 425, 30, 19),  // Yesterday, evening
            (2, 280, 18, 7),   // 2 days ago, morning
            (3, 200, 15, 17),  // 3 days ago, late afternoon
            (3, 150, 12, 22),  // 3 days ago, night (second session)
            (5, 290, 22, 8),   // 5 days ago, morning
            (6, 320, 24, 20),  // 6 days ago, evening
        ]
        
        // Record each session
        for session in sessions {
            let sessionDate = calendar.date(byAdding: .day, value: -session.dayOffset, to: today)!
            let sessionTime = calendar.date(bySettingHour: session.hour, minute: 0, second: 0, of: sessionDate)!
            let duration = TimeInterval(session.minutes * 60)
            
            // Create and save session manually
            let writingSession = WritingSession(
                wordCount: session.wordCount,
                duration: duration,
                date: sessionTime
            )
            
            // Add session to the manager
            WritingInsightsManager.shared.addSession(writingSession)
        }
    }
    
    static func clearSeedEntries(from viewModel: WritingViewModel) async {
        // Clear all entries
        await viewModel.clearEntries()
        
        // Restore user's original data if it exists
        if let originalEntries = restoreUserData() {
            for entry in originalEntries {
                await viewModel.addEntryWithCustomDate(
                    prompt: entry.prompt,
                    content: entry.content,
                    date: entry.date,
                    isFavorite: entry.isFavorite,
                    mode: entry.writingMode.rawValue
                )
            }
            // Clear the backup after successful restoration
            UserDefaults.standard.removeObject(forKey: previewModeBackupKey)
            
            // Ensure the entries are properly refreshed in the viewModel
            await MainActor.run {
                viewModel.refreshEntries()
            }
            
            print("✅ Restored \(originalEntries.count) original entries")
        }
        
        // Reset habits and achievements data
        HabitsManager.shared.resetAllData()
        UserDefaults.standard.removeObject(forKey: "unlockedAchievements")
    }
    
    // Get seed content and prompt for a specific day
    private static func seedContent(for dayIndex: Int) async -> (String, String) {
        // Use different content for each day to make it look more realistic
        switch dayIndex % 21 {
        case 0:
            return ("I found it when the floorboard creaked. Something hollow beneath. A small wooden box, aged but sturdy, edges worn smooth from handling. Inside were drawings—charcoal on yellowed paper. The figure was tall, angular, watchful. Standing in doorways, behind trees, at windows. My bedroom window. My office window. I would have dismissed them as fiction if not for one detail: my curtains. The specific pattern I'd only hung up last week. The drawings were dated three months ago.\n\nI'm not sleeping well now. I check the locks twice. I've started watching the shadows for movement, for some hint of that angular silhouette. Sometimes I feel I can sense someone looking at me. The strangest part is how familiar the handwriting on the dates looks. Like my own, but shakier, more desperate.", 
                    "Write about a mysterious object you found in an unexpected place.")
        case 1:
            return ("Last night's dream felt more real than my morning coffee. I was back in my childhood bedroom, but the walls kept fading between robin's egg blue and a deep maroon I didn't recognize. There was a music box on the dresser that hasn't existed since I was ten. When I opened it, instead of the ballerina, there was a miniature version of my current living room, complete with the stack of unread books and half-empty coffee cups. \n\nA tiny version of me sat on the couch, writing in a journal. The words jumped off the tiny page and floated to the ceiling of my childhood bedroom. They read exactly what I'm writing right now. I'm still not convinced I've actually woken up.", 
                    "Write about a dream that felt unusually real.")
        case 2:
            return ("I was replacing the carpet when my crowbar slipped, punching through the subfloor like it was cardboard. The hole revealed a small cavity beneath, and inside was a thick envelope, sealed with red wax bearing an unfamiliar crest. Inside, pages of handwritten text in what looked like Latin, and diagrams of the house—my house—but with rooms that don't exist. There's a basement marked on these plans. My house doesn't have a basement. But there's a corner of the kitchen where the floor sounds different when you walk across it.", 
                    "Write about a discovery made during a home renovation.")
        case 3:
            return ("My earliest memory is sitting in my grandmother's garden, watching her sing to her roses. She told me plants respond to voices, that they lean toward kindness. I was four, and I believed every word. Now I'm in my seventies, and my own garden is the envy of the neighborhood. I've never told anyone my secret: I don't sing to my plants. They sing to me. It started forty years ago, just after grandmother died. A soft humming from the peace lily she'd left me. Now it's a full chorus every morning. They tell me things—secrets about the neighbors, warnings about storms long before the weather service knows, sometimes lottery numbers. I've never played them. I think that would be cheating.", 
                    "Write about an unusual relationship with nature.")
        case 4:
            return ("The first time I thought it was a power surge. All the clocks in my apartment jumped ahead exactly 30 minutes at once. The second time, I was in the middle of a shower when the bathroom light flickered and my playlist skipped from Adele to a song I'd never heard before. When I checked my phone, the time had jumped 30 minutes again. Yesterday, it happened while I was making dinner. One moment I was chopping onions, the next I was standing at my front door with my coat on, keys in hand. My stove was off, the onions neatly diced in a bowl I don't remember filling. My watch showed exactly 30 minutes had passed. Today I found a note in my jacket pocket written in my handwriting: \"They're getting longer. Soon you won't come back.\"", 
                    "Write about unexplainable time jumps in someone's day.")
        case 5:
            return ("The watch was half-buried beneath the rosebushes. A man's timepiece, heavy silver with a tarnished face, the hands frozen at 3:42. I recognized it immediately as my father's, but that was impossible. My father had been wearing this exact watch when he disappeared fifteen years ago. The police report confirmed it. Yet here it was in my garden, in a spot I tend to daily, that couldn't possibly have concealed it until now. Most disturbing was how the earth around it was freshly disturbed, as if it had just been pushed up from below.", 
                    "Write about finding a familiar object in an impossible place.")
        case 6:
            return ("Mr. Chen, it's been quite some time. Your box has been with us for almost thirty years now.\" The storage manager led me deeper into the facility. My uncle's will had been specific—I was to collect his belongings on my 40th birthday, not a day before. I'd never met him, never even seen a photograph. He died before I was born. The manager unlocked a dusty room containing a single wooden crate. Inside was a collection of journals, all addressed to me, documenting my entire life in minute detail. My first steps. My first heartbreak. My marriage. My divorce. The entry from yesterday described me opening this very box. The final journal was blank except for tomorrow's date written on the first page.", 
                    "Write about an inheritance with an unexpected twist.")
        case 7:
            return ("Today was challenging. I tried to keep a positive outlook despite the setbacks at work. The project deadline got moved up by two weeks, which means I'll have to put in extra hours. But I'm grateful for the opportunity to prove myself. I took a walk during lunch to clear my head, and noticed the first signs of spring—tiny buds on the trees and a few brave crocuses pushing through the soil. It reminded me that seasons change, and so do difficult situations. Tomorrow I'll make a detailed plan to tackle the project in smaller chunks. For now, I'm going to enjoy this cup of tea and get a good night's sleep.", 
                    "Reflect on a challenge you faced today and how you responded to it.")
        case 8:
            return ("My grandmother's recipes always seemed to have a secret ingredient she'd never reveal. I've been trying to recreate her apple pie for years without success. Today, while cleaning out her old writing desk, I found a hidden compartment containing a small notebook. Inside were all her recipes, complete with the mysterious ingredients: emotions. Her apple pie called for 'three tablespoons of childhood wonder,' while her chicken soup needed 'a cup of compassion, harvested on a rainy day.' I thought it was just poetic nonsense until I tried making the pie while deliberately recalling the wonder I felt as a child seeing her magically pull it from the oven. It tasted exactly like hers for the first time.", 
                    "Write about discovering an unusual family secret.")
        case 9:
            return ("I've been watching the house across the street for three weeks now. The owners are away, but every night at exactly 9:17 PM, the upstairs light turns on for exactly eight minutes, then turns off. I've called the owners twice to check if they have timers set, or if someone is checking on the place. They don't, and no one is. I've considered calling the police, but what would I say? There's a punctual ghost? Last night I finally worked up the nerve to go over. The door was unlocked. The upstairs bedroom was empty except for a chair facing the window—my window. On the wall was a calendar with my daily schedule written in meticulous detail, and tonight's entry simply read: 'Comes to visit.'", 
                    "Write about noticing something unusual in a neighboring house.")
        case 10:
            return ("I started noticing the numbers about a month ago. Small sequences appearing everywhere in my daily life: receipts, license plates, page numbers of books that fell open randomly. At first, I thought it was that phenomenon where you buy a red car and suddenly see red cars everywhere. But then I realized the numbers were forming a pattern, a message of sorts. Last week, out of curiosity, I used them as lottery numbers. I won. Not the jackpot, but enough to pay off my debts. Yesterday, new numbers started appearing. I followed them to an address on the edge of town. Inside the abandoned building was a room with a single table. On it sat an envelope with my name on it, containing a list of dates and events. The first was my lottery win. The second is tomorrow: 'Car accident, 8:17 AM, Pine and Elm.' I've called in sick to work. I'm not leaving my house.", 
                    "Write about someone who starts noticing strange patterns in their life.")
        case 11:
            return ("When my sister died, she left me her collection of antique mirrors. I never understood her fascination with them, but I dutifully hung them around my apartment. Three nights ago, I woke up at 3 AM to use the bathroom and noticed something odd in the hallway mirror—my reflection was wearing different pajamas. Last night, my reflection smiled at me before I did. This morning, I called in sick to work because my reflection didn't show up at all. Tonight, I covered all the mirrors with sheets before going to bed, but I just woke up to find all the sheets neatly folded on the floor. In the darkness, I can hear soft tapping coming from every mirror in the house.", 
                    "Write about mirrors that don't behave as they should.")
        case 12:
            return ("I committed to writing daily as part of my morning routine, and I'm already seeing benefits. Even just 15 minutes of putting thoughts on paper helps clear my mind for the day ahead. I've been exploring memories from childhood lately—today I wrote about that summer camping trip when I was ten. I'd forgotten so many details until I started writing: the smell of pine needles, the way the lake mist rose in the mornings, finding those unusual rock formations with dad. It's strange how writing can resurrect sensory experiences I thought were long gone. Tomorrow I plan to write about current challenges at work—I find that exploring difficult topics through writing often reveals new perspectives I hadn't considered.", 
                    "Write about how a regular practice has changed your perspective.")
        case 13:
            return ("I've always been able to hear the dead, but only on Wednesdays. They're not scary or ominous—mostly they're just confused and a bit sad. They ask me to pass messages to loved ones or help them remember the name of that book they never finished. I run a flower shop as my regular job, but on Wednesdays I close early and set up a small table in the back room. Word has spread among the living with their grief and among the dead with their unfinished business. I don't charge for these sessions. How could I? Last Wednesday, my mother came through for the first time since her passing. She didn't have a message. She just wanted to sit in silence with me, surrounded by the flowers she loved.", 
                    "Write about someone with an unusual ability that they only use on specific days.")
        case 14:
            return ("The subway car was nearly empty when I boarded. Just me and an elderly woman with a large carpet bag. At the next stop, she moved to sit directly across from me. 'I believe this belongs to you,' she said, pulling a small wooden box from her bag. It was my grandfather's pipe case, which had been buried with him ten years ago. Inside was a folded note in his handwriting: 'There's still time to change your mind about tomorrow.' Tomorrow is my wedding day. No one in my family has met my fiancé. The elderly woman got off at the next stop, but her carpet bag remained. Inside were photos of my fiancé with different names, different families, in different decades, never aging a day.", 
                    "Write about receiving an ominous warning from an unlikely source.")
        case 15:
            return ("The wind chimes showed up on my porch one morning. I didn't think much of it—probably a gift from a neighbor or a misdelivery. They were beautiful: seven crystal pendants that caught the light in hypnotic ways. That night, a storm rolled in, and the chimes played a melody so complex and beautiful I recorded it on my phone. When I listened to the recording the next day, hidden in the notes was a woman's voice whispering what sounded like coordinates. Out of curiosity, I looked them up. They led to a small island in the Pacific that had been uninhabited for centuries. As I searched for information about the island, an email arrived from an address of random numbers: 'We've been trying to reach you. Thank you for finally answering. Preparations for your arrival are underway.'", 
                    "Write about receiving a mysterious gift that leads to an unexpected invitation.")
        case 16:
            return ("I've been participating in the journaling challenge all week, and it's helping me process thoughts I've been avoiding. Today I wrote about my fear of change, specifically the career shift I've been contemplating. Putting it on paper made me realize I'm not afraid of failing—I'm afraid of succeeding and still feeling unsatisfied. That insight alone was worth the time spent writing. I've also noticed I sleep better on days when I write, as if offloading thoughts onto paper keeps them from circling in my mind at night. The prompts have been helpful starting points, but I'm finding myself writing beyond them, exploring connected memories and feelings. I'm going to continue this practice even after the challenge ends.", 
                    "Write about an insight you gained through reflection.")
        case 17:
            return ("They arrive every year on the first day of winter, their boats gliding silently through the morning mist. No one knows where they come from. They never speak, communicating only through elaborate hand gestures and by leaving carefully arranged objects—seashells, feathers, small carved figures—on doorsteps. They spend exactly three days in our town, repairing things: broken fences, cracked windows, damaged roofs. They never accept payment, though we leave food and supplies which sometimes disappear overnight. On the morning of the fourth day, they're gone, leaving no trace except for the repairs and a sense of lightness throughout the town. We've learned not to take pictures or videos—they always come out blank. Some years back, a research team tried to follow their departure. The boats and their occupants vanished into the mist, and the team's instruments malfunctioned for weeks afterward.", 
                    "Write about mysterious visitors who come to a town annually.")
        case 18:
            return ("I've been working on a novel for almost two years now, and today I reached a significant milestone: completing the first draft. It's messy and needs substantial revision, but finishing the draft feels like crossing an important threshold. I celebrated with a walk through the park and my favorite coffee. While writing the final scene, I found myself unexpectedly emotional—these characters have been living in my mind for so long, and bringing their story to a (draft) conclusion felt surprisingly poignant. Tomorrow I'll begin the revision plan, but tonight I'm just savoring the accomplishment. I never truly believed I'd finish a novel-length manuscript, but here I am. Sometimes persistence really does pay off.", 
                    "Write about completing a long-term creative project.")
        case 19:
            return ("Every night at exactly 11:11, my phone rings. The caller ID shows my own number. For weeks, I let it go to voicemail, but no message was ever left. Last night, I finally answered. The connection was staticky, but I could make out a voice that sounded like my own, only older, more tired. It kept repeating, 'Don't go to work on Tuesday.' I asked why, but the call dropped. My company just announced mandatory overtime for Tuesday to complete a project. I called my manager to request the day off, and she was surprisingly understanding. This morning, I saw on the news that a fire broke out overnight in our office building. The only area affected was my department. No one was hurt, but all the computer equipment was destroyed. Tonight my phone rang at 11:10. The message was different: 'There's more to fix.'", 
                    "Write about receiving a warning from an impossible source.")
        case 20:
            return ("I knew immediately it was me—not a twin or a doppelgänger, but me. She wore clothes I didn't own and had a thin scar across her left cheek that I don't have. But the eyes were mine, holding secrets I hadn't learned yet.\n\n\"Finally,\" she said, stepping past me into the apartment. She moved with assurance, familiar with the space, trailing fingers across surfaces like she was checking for dust.\n\n\"Who are you?\" A stupid question. I knew who she was.\n\n\"You know better questions than that.\" Her smile never reached her eyes. \"Ask me when I'm from. Ask me why I'm here.\"\n\nI couldn't form the words. She sighed, impatient with my hesitation.\n\n\"I have three hours before the window closes again. We need to change what happens tomorrow. I've tried four times now, and I'm running out of chances to get it right.\"", 
                    "Write about meeting yourself from another time.")
        default:
            return ("Today I committed to my daily writing practice again. It's becoming easier to just sit down and begin without overthinking it. I wrote about the walk I took this morning, paying special attention to details I normally overlook: the pattern of bark on the sycamore trees, the way the light filtered through leaves creating shifting patterns on the path, the different walking paces of people I passed. I'm finding that regular writing is helping me become more observant in daily life, as if my brain is constantly collecting material. Even mundane moments seem to have more texture and meaning when I know I might transform them into words later. Tomorrow I want to experiment with writing from a different perspective—perhaps describing my neighborhood as if I were seeing it for the first time.", 
                   "Reflect on how you're experiencing the world differently through regular writing.")
        }
    }
}
