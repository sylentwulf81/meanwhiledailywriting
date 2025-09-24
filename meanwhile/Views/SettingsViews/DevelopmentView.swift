import SwiftUI

struct DevelopmentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        List {
            Section(header: Text("Data Management")) {
                Button("Clear All Entries") {
                    Task {
                        await viewModel.clearEntries()
                        alertMessage = "All entries cleared"
                        showingAlert = true
                    }
                }
                .foregroundColor(.red)
                
                Button("Populate App Store Data") {
                    Task {
                        await populateAppStoreData()
                        alertMessage = "App populated with realistic data for screenshots"
                        showingAlert = true
                    }
                }
                .foregroundColor(themeManager.currentTheme.accent)
            }
            
            Section(header: Text("Testing")) {
                NavigationLink("Test Launch Image") {
                    LaunchImageTestView()
                }
                
                NavigationLink("Test Milestone Popup") {
                    MilestonePopupTestView()
                }
                
                NavigationLink("Test Prompt Generation") {
                    if #available(iOS 26.0, *) {
                        PromptGenerationTestView()
                    } else {
                        // Fallback on earlier versions
                    }
                }
                
                NavigationLink("Test Notifications") {
                    NotificationTestView()
                        .environmentObject(themeManager)
                }

                // Inline quick triggers
                Button("Trigger Reminder Now (3s)") {
                    Task { await NotificationManager.shared.triggerImmediateReminderNow() }
                }
                Button("Trigger Prompt Now (3s)") {
                    Task { await NotificationManager.shared.triggerWritingPromptNow() }
                }
                Button("Trigger Remember This Now (3s)") {
                    Task { await NotificationManager.shared.triggerRememberThisNow() }
                }
                Button("Trigger Missed-Yesterday Nudge (3s)") {
                    Task { await NotificationManager.shared.triggerMissedYesterdayNudgeNow() }
                }
            }
            
            Section(header: Text("Debug Info")) {
                HStack {
                    Text("Total Entries")
                    Spacer()
                    Text("\(viewModel.entries.count)")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Current Streak")
                    Spacer()
                    Text("\(HabitsManager.shared.currentStreak)")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Lifetime Days")
                    Spacer()
                    Text("\(HabitsManager.shared.lifetimeWritingDays)")
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Development")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu("Reset…") {
                    Button("Reset Engagement State") {
                        Task {
                            await NotificationManager.shared.resetEngagementState()
                            alertMessage = "Engagement state reset"
                            showingAlert = true
                        }
                    }
                    Button("Clear Entries + Habits") {
                        Task {
                            await viewModel.clearEntries()
                            try? await HabitsManager.shared.refreshData()
                            alertMessage = "Entries and habits cleared"
                            showingAlert = true
                        }
                    }
                }
            }
        }
        .alert("Development Action", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }
    
    // MARK: - App Store Data Population
    
    private func populateAppStoreData() async {
        print("🎯 Starting app data population for App Store screenshots...")
        
        // Sample entries with realistic content spanning several months
        let sampleEntries: [(String, String, WritingEntry.WritingMode, PromptGenre, Date, Bool)] = [
            // Recent entries (last few days)
            ("What is a memory that always makes you feel safe?", "I remember sitting on my grandmother's porch during summer storms. The way the rain would patter against the tin roof while she told stories about her childhood. The smell of fresh earth and the distant rumble of thunder created this perfect cocoon of safety. Even now, when I hear rain on a roof, I feel that same sense of being protected and loved.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -1, to: Date())!, false),
            
            ("A detective, famous for solving unsolvable murders, is now suspected of murder.", "Detective Sarah Chen had spent twenty years building her reputation as the woman who could solve any case. Her colleagues called her 'The Ghost' because she could find evidence where others saw nothing. But now, standing over the body of her former partner, she realized that her greatest strength had become her greatest weakness.", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -2, to: Date())!, true),
            
            ("Describe a moment when you felt like your life transformed. You cannot use the letter 'e'.", "That morning, I stood at my window watching dawn break. Light slowly filled my room, and I knew nothing would stay the same. My old world was fading, making way for something unknown but vital. I took a deep breath and said goodbye to who I was.", .dailyHabit, .poetry, Calendar.current.date(byAdding: .day, value: -3, to: Date())!, false),
            
            // Last week
            ("Write about a time you felt completely seen or understood.", "It was during my third year of college when I was struggling with my major. I felt lost and uncertain about my future. My professor, Dr. Martinez, pulled me aside after class one day. She didn't give me advice or tell me what to do. Instead, she simply said, 'I see how hard you're working, and I see how much you care. That's enough for now.'", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -7, to: Date())!, false),
            
            ("A shadow moves in the corner of your eye, but when you turn to look, it's gone.", "I've been seeing it for weeks now. Always in the same spot—the corner of my bedroom where the old oak tree casts its shadow through the window. At first, I thought it was just the wind moving the branches. But the shadow moves even when there's no wind, and it seems to have a shape that's distinctly human.", .storyteller, .horror, Calendar.current.date(byAdding: .day, value: -8, to: Date())!, true),
            
            // Last month
            ("Write about your favorite person.", "My sister Maya is the most extraordinary person I know. She has this incredible ability to find beauty in the most ordinary moments. When we were kids, she would turn our backyard into a magical kingdom, and our old treehouse into a castle. Even now, as adults, she can make me laugh until my sides hurt with just a look.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -18, to: Date())!, true),
            
            ("A powerful hero discovers that the great enemy they've been facing was someone they once trusted completely.", "Commander Alex Rivera had spent five years hunting the terrorist known as 'The Shadow.' The attacks had been brutal, methodical, and seemingly random. But when Alex finally cornered The Shadow in an abandoned warehouse, the mask came off to reveal the face of their former mentor.", .storyteller, .superHero, Calendar.current.date(byAdding: .day, value: -22, to: Date())!, false),
            
            // Two months ago
            ("What's a story you tell often, and why do you think you return to it?", "I always tell the story of how I got lost in the woods when I was eight years old. It was supposed to be a short hike with my family, but I wandered off to follow a butterfly and ended up completely turned around. I was terrified at first, but then I found a small stream and followed it until I came across a park ranger.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -35, to: Date())!, false),
            
            ("A child is born without a face. At night, it wears the faces of family members — including yours.", "The doctors said it was impossible. Babies are born with faces, even if they have birth defects. But little Emma was different. Her skin was smooth where her features should have been, like a blank canvas. The first night we brought her home, I woke up to find her sleeping peacefully in her crib—with my face.", .storyteller, .horror, Calendar.current.date(byAdding: .day, value: -40, to: Date())!, true),
            
            ("Write a love poem to yourself.", "To the one who carries my heart, who knows my deepest fears and wildest dreams. You are stronger than you know, more beautiful than you see. Your laughter is music, your tears are poetry. You are worthy of love, of joy, of all the good things life has to offer.", .dailyHabit, .poetry, Calendar.current.date(byAdding: .day, value: -45, to: Date())!, false),
            
            // Three months ago
            ("Describe a moment that changed the way you see the world, but which seemed small or unimportant at the time.", "I was waiting for the bus on a rainy Tuesday morning when I saw an elderly man struggling to open his umbrella. A teenage boy, who looked like he'd rather be anywhere else, walked over and held the umbrella for the man while he got settled. It took maybe thirty seconds, but something about that simple act of kindness shifted something in me.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -60, to: Date())!, false),
            
            ("A villain has outlasted all of the heroes and retired, powerful and comfortable, to their private island lair.", "Dr. Victoria Black had been the most feared supervillain of her generation. She'd defeated every hero who'd tried to stop her, and now, at the age of 65, she'd retired to her private island in the Caribbean. She spent her days reading, gardening, and occasionally using her powers to help local fishermen during storms.", .storyteller, .superHero, Calendar.current.date(byAdding: .day, value: -65, to: Date())!, false),
            
            ("What's the kindest thing someone ever said to you? Why did it stay with you?", "When I was in high school, I was struggling with depression and felt completely alone. My English teacher, Mrs. Rodriguez, pulled me aside after class one day and said, 'You have a beautiful mind, and the world needs to hear what you have to say.' It was such a simple thing, but it made me feel seen and valued in a way I hadn't felt in months.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -70, to: Date())!, true),
            
            // Four months ago
            ("You inherit a house you've never seen from a relative no one remembers.", "The letter arrived on a Tuesday, typed on official-looking stationery. My great-aunt Margaret had died and left me her house in a small town I'd never heard of. The strange thing was, no one in my family had ever mentioned her. When I arrived at the address, I found a beautiful Victorian house that looked like it belonged in a fairy tale.", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -85, to: Date())!, false),
            
            ("Write about a seemingly insignificant moment that you remember in great detail.", "I was seven years old, sitting on the kitchen floor while my mother made dinner. The radio was playing an old jazz song, and the afternoon sun was streaming through the window, creating patterns of light on the linoleum. My mother was humming along to the music, and I remember thinking that this moment was perfect.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -90, to: Date())!, false),
            
            ("A hero with immense power is confronted with a threat that cannot be defeated by physical force.", "Captain Thunder could level buildings with a single punch, but he was powerless against the spreading despair that was consuming his city. People were giving up hope, losing their will to live. No matter how many villains he defeated, the darkness kept growing. He realized that his greatest strength—his physical power—was useless against this enemy.", .storyteller, .superHero, Calendar.current.date(byAdding: .day, value: -95, to: Date())!, true),
            
            // Five months ago
            ("What's a question you've been carrying for years, unanswered?", "I've always wondered what my life would be like if I had made different choices. Not the big, obvious ones, but the small decisions that seemed insignificant at the time. What if I had taken that different route to work that day? What if I had said yes to that coffee invitation? What if I had chosen a different major in college?", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -110, to: Date())!, false),
            
            ("The town clock tower rings thirteen times. No one admits to hearing it but you.", "It started last week. Every night at midnight, the old clock tower would strike thirteen times instead of twelve. I asked my neighbors about it, but they all looked at me like I was crazy. 'The clock only has twelve numbers,' they said. 'It can't strike thirteen.' But I know what I heard.", .storyteller, .horror, Calendar.current.date(byAdding: .day, value: -115, to: Date())!, false),
            
            ("Write about a choice you made. Write about what would have happened if you had chosen the opposite.", "When I was offered the job in New York, I said no. I chose to stay in my hometown, close to family and friends. But sometimes I wonder what my life would be like if I had said yes. Would I be living in a tiny apartment in Brooklyn, working for a prestigious company? Would I have met different people, had different experiences?", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -120, to: Date())!, true),
            
            // Six months ago
            ("Describe someone who makes you feel loved.", "My grandmother has this way of making everyone feel special. When she looks at you, it's like she's seeing the best version of yourself. She remembers every detail about your life—your favorite foods, your dreams, your fears. She has this incredible ability to make you feel like you're the most important person in the world when you're with her.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -135, to: Date())!, false),
            
            ("A locked journal is found in the walls of your new apartment. Every page is dated tomorrow.", "I was renovating my new apartment when I found it—a leather-bound journal hidden behind the drywall. The lock was old and rusted, but I managed to open it. Inside, every page was filled with handwriting that looked like mine, but I had never written these words. The strangest part was that every entry was dated tomorrow.", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -140, to: Date())!, false),
            
            ("What does 'home' mean to you?", "Home isn't just a place for me—it's a feeling. It's the sound of my mother's voice on the phone, the smell of my favorite coffee brewing in the morning, the way my cat curls up next to me when I'm reading. It's the people who know me better than I know myself, who love me despite my flaws.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -145, to: Date())!, true),
            
            // Seven months ago
            ("Write about a time you disappointed yourself. What happened afterwards? What did you learn from it?", "I had been training for months for a marathon, but on the day of the race, I gave up at mile 18. My legs were tired, and my mind was telling me I couldn't finish. I walked off the course and went home, feeling like a failure. But in the weeks that followed, I realized that giving up taught me more about myself than finishing would have.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -160, to: Date())!, false),
            
            ("A sidekick is forced into the spotlight when their vigilante mentor mysteriously vanishes.", "Robin had always been content to work in the shadows, supporting Batman from behind the scenes. But when the Dark Knight disappeared without a trace, Gotham City was left vulnerable. Robin knew he wasn't ready to take on the mantle, but he also knew that the city needed a hero.", .storyteller, .superHero, Calendar.current.date(byAdding: .day, value: -165, to: Date())!, false),
            
            ("Describe your relationship with silence - do you like or dislike it? Is it necessary for you or do you prefer noise? Why?", "I have a complicated relationship with silence. Sometimes I crave it—the peace and clarity it brings, the way it allows my thoughts to settle. But other times, silence feels heavy and oppressive, like it's pressing down on me. I think my relationship with silence depends on my emotional state.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -170, to: Date())!, true),
            
            // Eight months ago
            ("What's something you once considered a flaw that you now see as a strength?", "I used to think my sensitivity was a weakness. I cried easily, felt things deeply, and was often overwhelmed by the emotions of others. I tried to toughen up, to be less emotional. But over time, I've come to see my sensitivity as a gift. It allows me to connect deeply with others, to understand their pain and joy.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -185, to: Date())!, false),
            
            ("You wake up to find your photo in the newspaper — listed under a missing person report.", "I was having my morning coffee when I saw it—my face staring back at me from the local newspaper. The headline read 'Local Woman Missing for Three Days,' and there was my photo, taken from my social media profile. But I was sitting right there, reading the paper.", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -190, to: Date())!, false),
            
            ("Write about a moment of transformation using only colors and light.", "The room was dark, shadows dancing on the walls. Then, slowly, light began to filter through the window—first pale yellow, then warm orange, finally brilliant gold. The shadows retreated, replaced by a soft glow that seemed to come from within. Everything changed in that moment.", .dailyHabit, .poetry, Calendar.current.date(byAdding: .day, value: -195, to: Date())!, true),
            
            // Nine months ago
            ("What's a piece of advice you didn't understand until much later?", "When I was younger, my grandfather used to say, 'The best time to plant a tree was twenty years ago. The second best time is now.' I thought it was just about gardening. It wasn't until I was in my thirties, struggling with career changes and personal growth, that I understood what he meant.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -210, to: Date())!, false),
            
            ("A hero offers the villain a choice that could change everything.", "Superman had defeated Lex Luthor countless times, but this time was different. Instead of sending him to prison, Superman offered him a chance at redemption. 'You're brilliant, Lex. You could use your intelligence to help people instead of hurting them. I'm offering you a choice—join me in making the world better, or continue down the path you're on.'", .storyteller, .superHero, Calendar.current.date(byAdding: .day, value: -215, to: Date())!, false),
            
            ("Write about a personal truth you rarely share out loud.", "I'm afraid of being forgotten. Not in the grand scheme of things—I know I won't be remembered in history books. But I'm afraid that the people I love will forget the little things about me. The way I laugh, the stories I tell, the way I make their coffee.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -220, to: Date())!, true),
            
            // Ten months ago
            ("Describe an object you've kept for sentimental reasons and why it matters to you.", "I have a small, worn teddy bear that I've kept since I was a child. It's missing an eye and has patches where the fur has worn away, but I can't bear to part with it. My grandmother gave it to me when I was sick with the flu, and she sat by my bedside for days, reading me stories and holding my hand.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -235, to: Date())!, false),
            
            ("A secret is revealed that changes everything.", "I had been living a lie for ten years. My entire identity was built on a foundation of deception, and I didn't even know it. When the truth finally came out, it was like the ground had been pulled out from under me. Everything I thought I knew about myself was wrong.", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -240, to: Date())!, false),
            
            ("What's something you once considered impossible that now seems possible, even trivial?", "When I was younger, I thought learning to play the guitar was impossible. I had no musical talent, no sense of rhythm, and my fingers felt clumsy and uncoordinated. But last year, I decided to try anyway. I started with simple chords, practiced every day, and slowly, very slowly, I began to improve.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -245, to: Date())!, true),
            
            // Eleven months ago
            ("Write a letter to your future self—five years from now.", "Dear Future Me, I hope you're doing well. I hope you've found the courage to pursue your dreams and the strength to overcome the challenges that life has thrown your way. I hope you've learned to be kinder to yourself, to celebrate your successes, and to forgive your failures.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -260, to: Date())!, false),
            
            ("A message is left on your answering machine that you can't quite make out.", "The message was garbled, like it was recorded underwater or through a bad connection. I could hear a voice—it sounded familiar, but I couldn't place it. The words were distorted, but I thought I heard my name and something about 'danger' and 'tonight.'", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -265, to: Date())!, false),
            
            ("Write about the moment you knew a friendship had changed forever, for better or for worse.", "It was during a dinner party at my friend's house. We had been close for years, but something felt different that night. The conversation was stilted, the laughter forced. I realized that we had grown in different directions, that the things that had once bound us together no longer mattered to either of us.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -270, to: Date())!, true),
            
            // Twelve months ago
            ("What is something you used to love but outgrew. What did it mean to you then?", "When I was a teenager, I was obsessed with a particular band. I knew every lyric, every chord, every detail about the band members' lives. Their music was the soundtrack to my adolescence, and I thought I would love them forever. But as I grew older, my tastes changed.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -285, to: Date())!, false),
            
            ("A stranger appears in your life, briefly, and is gone just as quickly, however they make a huge impact.", "I met her on a train platform in the rain. She was reading a book I loved, and we struck up a conversation. For the next hour, we talked about everything—books, dreams, fears, hopes. She had this incredible way of making me feel understood and seen.", .storyteller, .mystery, Calendar.current.date(byAdding: .day, value: -290, to: Date())!, false),
            
            ("What's a moment you realized you had grown up?", "I was at my parents' house for dinner, and my mother asked me for advice about a problem she was having at work. As I listened and offered suggestions, I realized that our roles had shifted. I was no longer the child seeking guidance—I was the adult providing it.", .dailyHabit, .personal, Calendar.current.date(byAdding: .day, value: -295, to: Date())!, true)
        ]
        
        // Create entries
        let entries = sampleEntries.map { entryData in
            WritingEntry(
                date: entryData.4,
                prompt: entryData.0,
                content: entryData.1,
                isFavorite: entryData.5,
                writingMode: entryData.2,
                genre1: entryData.3.rawValue
            )
        }
        
        // Save entries to EntryStore
        let entryStore = EntryStore.shared
        entryStore.setEntries(entries)
        
        // Update viewModel
        await MainActor.run {
            viewModel.entries = entries
        }
        
        print("✅ Created \(entries.count) writing entries spanning 12 months")
        
        // Calculate and set habit data
        let calendar = Calendar.current
        let writtenDates = entries.map { calendar.startOfDay(for: $0.date) }
        let uniqueDates = Array(Set(writtenDates)).sorted()
        
        // Calculate streaks
        var currentStreak = 0
        var longestStreak = 0
        var tempStreak = 0
        
        for i in 0..<uniqueDates.count {
            if i == 0 {
                tempStreak = 1
            } else {
                let previousDate = uniqueDates[i-1]
                let currentDate = uniqueDates[i]
                let daysBetween = calendar.dateComponents([.day], from: previousDate, to: currentDate).day ?? 0
                
                if daysBetween == 1 {
                    tempStreak += 1
                } else {
                    tempStreak = 1
                }
            }
            
            longestStreak = max(longestStreak, tempStreak)
        }
        
        // Calculate current streak (from most recent date)
        if let lastDate = uniqueDates.last {
            var streakDate = lastDate
            currentStreak = 0
            
            while uniqueDates.contains(streakDate) {
                currentStreak += 1
                streakDate = calendar.date(byAdding: .day, value: -1, to: streakDate)!
            }
        }
        
        // Set habit data in UserDefaults
        let userDefaults = UserDefaults.standard
        userDefaults.set(currentStreak, forKey: "currentStreak")
        userDefaults.set(longestStreak, forKey: "longestStreak")
        userDefaults.set(uniqueDates.last, forKey: "lastWritingDate")
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let dateStrings = uniqueDates.map { dateFormatter.string(from: $0) }
        userDefaults.set(dateStrings, forKey: "writtenDates")
        
        // Unlock some achievements
        let unlockedAchievements: [String] = [
            "streak_1", "streak_3", "streak_7", "streak_14", "streak_30",
            "lifetime_1", "lifetime_10", "lifetime_25", "lifetime_50",
            "early_bird", "night_owl"
        ]
        
        userDefaults.set(unlockedAchievements, forKey: "unlockedAchievements")
        
        // Force refresh of habits data
        try? await HabitsManager.shared.syncWithEntriesData()
        
        print("📊 Set habit data: Current streak = \(currentStreak), Longest streak = \(longestStreak), Total days = \(uniqueDates.count)")
        print("🏆 Unlocked achievements: \(unlockedAchievements)")
        
        // Post notification to refresh UI
        NotificationCenter.default.post(name: Notification.Name("HabitsDataChanged"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("EntriesShouldRefresh"), object: nil)
    }
} 
