// Prompt sharing and syncing to iCloud has been removed. All prompts are now generated and stored locally, and never uploaded or downloaded from the cloud.

import Foundation
import SwiftUI
import os.log

struct PromptRecord: Codable {
    let text: String
    let date: Date
    let index: Int // For tracking which prompt was used (for hand-written)
}

@MainActor
class PromptManager: ObservableObject {
    static let shared = PromptManager()
    private let calendar = Calendar.current
    private let userDefaults = UserDefaults.standard
    
    // Keys for daily prompt tracking
    private let dailyPromptIndexKeyPrefix = "dailyPromptIndex_"
    private let dailyPromptDateKeyPrefix = "dailyPromptDate_"
    private let seenPromptsKeyPrefix = "seenPrompts_"
    
    @Published private(set) var isGenerating = false
    @Published var refreshTrigger: Int = 0
    @Published private(set) var promptsLastUpdated: Date = Date()
    
    private init() {
        // No initialization needed - prompts are generated on-demand
    }
    
    // MARK: - Daily Prompt Index and Date Tracking
    
    /// Retrieves today's stored prompt index for a genre, if it exists and is valid for today.
    private func dailyPromptIndex(for genre: PromptGenre) -> Int? {
        let indexKey = dailyPromptIndexKeyPrefix + genre.rawValue
        let dateKey = dailyPromptDateKeyPrefix + genre.rawValue
        
        guard let storedDate = userDefaults.object(forKey: dateKey) as? Date else {
            return nil
        }
        // Check if the stored date is today
        if !calendar.isDateInToday(storedDate) {
            return nil
        }
        let index = userDefaults.integer(forKey: indexKey)
        // If index is zero but no stored date, treat as nil (safe guard)
        return index
    }
    
    /// Saves the daily prompt index and current date for a genre.
    private func saveDailyPromptIndex(_ index: Int, for genre: PromptGenre) {
        let indexKey = dailyPromptIndexKeyPrefix + genre.rawValue
        let dateKey = dailyPromptDateKeyPrefix + genre.rawValue
        userDefaults.set(index, forKey: indexKey)
        userDefaults.set(Date(), forKey: dateKey)
    }
    
    // MARK: - Seen Prompts Tracking
    
    /// Tracks which prompts have been seen for each genre to avoid repeats
    private func seenPromptIndices(for genre: PromptGenre) -> Set<Int> {
        let key = seenPromptsKeyPrefix + genre.rawValue
        if let data = userDefaults.data(forKey: key),
           let indices = try? JSONDecoder().decode(Set<Int>.self, from: data) {
            return indices
        }
        return []
    }
    
    private func saveSeenPromptIndices(_ indices: Set<Int>, for genre: PromptGenre) {
        let key = seenPromptsKeyPrefix + genre.rawValue
        if let data = try? JSONEncoder().encode(indices) {
            userDefaults.set(data, forKey: key)
        }
    }
    
    private func resetSeenPromptIndices(for genre: PromptGenre) {
        let key = seenPromptsKeyPrefix + genre.rawValue
        userDefaults.removeObject(forKey: key)
    }
    
    /// Selects a new unseen prompt index for the genre, resetting seen indices if all have been seen.
    /// Returns the selected prompt index.
    private func selectNewPromptIndex(for genre: PromptGenre, promptCount: Int) -> Int {
        var seen = seenPromptIndices(for: genre)
        var availableIndices = Array(0..<promptCount).filter { !seen.contains($0) }
        if availableIndices.isEmpty {
            // All prompts seen, reset seen set
            seen = []
            availableIndices = Array(0..<promptCount)
        }
        let chosenIndex = availableIndices.randomElement() ?? 0
        seen.insert(chosenIndex)
        saveSeenPromptIndices(seen, for: genre)
        return chosenIndex
    }

    // MARK: - Prompt Retrieval
    
    /// Retrieves the prompt for a given genre.
    /// Guarantees exactly one prompt per genre per day, consistent across launches,
    /// and ensures no repeats until all prompts in the genre have been cycled through.
    func getPrompt(for genre: PromptGenre) -> String {
        // Get the prompts array for the genre
        let prompts: [String]
        switch genre {
        case .personal: prompts = HandwrittenPrompts.personal
        case .mystery: prompts = HandwrittenPrompts.mystery
        case .sciFi: prompts = HandwrittenPrompts.sciFi
        case .fantasy: prompts = HandwrittenPrompts.fantasy
        case .romance: prompts = HandwrittenPrompts.romance
        case .horror: prompts = HandwrittenPrompts.horror
        case .superHero: prompts = HandwrittenPrompts.superHero
        }

        // Check if a prompt index for today exists and is valid
        if let savedIndex = dailyPromptIndex(for: genre),
           savedIndex >= 0 && savedIndex < prompts.count {
            // Return the prompt at savedIndex
            return prompts[savedIndex]
        }

        // No valid prompt saved for today, select a new unseen prompt index, save it with today's date
        let chosenIndex = selectNewPromptIndex(for: genre, promptCount: prompts.count)
        saveDailyPromptIndex(chosenIndex, for: genre)

        return prompts[chosenIndex]
    }
    
    // MARK: - Testing Methods
    
    /// Regenerates prompts for all genres for today (testing only)
    func regeneratePromptsForToday() {
        for genre in PromptGenre.allCases {
            // Clear today's prompt for this genre
            userDefaults.removeObject(forKey: dailyPromptIndexKeyPrefix + genre.rawValue)
            userDefaults.removeObject(forKey: dailyPromptDateKeyPrefix + genre.rawValue)
        }
        promptsLastUpdated = Date()
        refreshTrigger += 1
    }
    
    /// Regenerates prompt for a specific genre for today (testing only)
    func regeneratePromptForToday(genre: PromptGenre) {
        userDefaults.removeObject(forKey: dailyPromptIndexKeyPrefix + genre.rawValue)
        userDefaults.removeObject(forKey: dailyPromptDateKeyPrefix + genre.rawValue)
    }

    // MARK: - Cache Maintenance
    
    func clearAllPrompts() {
        // Clear seen prompt indices and daily prompt indices/dates for all genres
        for genre in PromptGenre.allCases {
            resetSeenPromptIndices(for: genre)
            userDefaults.removeObject(forKey: dailyPromptIndexKeyPrefix + genre.rawValue)
            userDefaults.removeObject(forKey: dailyPromptDateKeyPrefix + genre.rawValue)
        }
        promptsLastUpdated = Date()
        refreshTrigger += 1
    }
} 
