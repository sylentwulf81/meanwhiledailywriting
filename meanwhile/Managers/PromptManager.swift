// Prompt sharing and syncing to iCloud has been removed. All prompts are now generated and stored locally, and never uploaded or downloaded from the cloud.

import Foundation
import SwiftUI
import os.log
#if canImport(FoundationModels)
import FoundationModels
#endif

struct PromptRecord: Codable {
    let text: String
    let date: Date
    let index: Int? // For tracking which prompt was used (for hand-written)
}

@MainActor
/// We now only generate and store prompts locally for Apple Intelligence-enabled devices,
/// and do not sync prompts to iCloud.
class PromptManager: ObservableObject {
    static let shared = PromptManager()
    private let calendar = Calendar.current
    private let userDefaults = UserDefaults.standard
    // The key now points to a dictionary of prompts.
    private let promptsKey = "storedGenrePrompts"
    private let seenPromptsKeyPrefix = "seenPrompts_"
    
    @Published private(set) var isGenerating = false
    
    private var storedPrompts: [String: PromptRecord] = [:]

    private init() {
        loadStoredPrompts()
    }
    
    private func loadStoredPrompts() {
        if let data = userDefaults.data(forKey: promptsKey),
           let decoded = try? JSONDecoder().decode([String: PromptRecord].self, from: data) {
            storedPrompts = decoded
        }
    }
    
    private func saveStoredPrompts() {
        if let data = try? JSONEncoder().encode(storedPrompts) {
            userDefaults.set(data, forKey: promptsKey)
        }
    }
    
    private func hasValidPrompt(for genre: PromptGenre) -> Bool {
        guard let record = storedPrompts[genre.rawValue] else { return false }
        return calendar.isDateInToday(record.date)
    }
    
    // MARK: - Seen Prompts Tracking (for non-LLM devices)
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

    // MARK: - Prompt Generation
    
    /// Ensures that a valid, non-expired prompt exists for every genre.
    /// This should be called once on app startup.
    /// Prompts are only generated locally on devices running iOS 26+ with FoundationModels available.
    /// Otherwise, fallback prompts are used.
    func generateDailyPromptsIfNeeded() async {
        guard !isGenerating else { return }
        isGenerating = true
        var didGenerate: Bool = false

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let systemModel = SystemLanguageModel.default
            guard systemModel.isAvailable else {
                // Use hand-written prompt logic below
                generateHandwrittenPromptsIfNeeded()
                isGenerating = false
                return
            }

            let session = LanguageModelSession()
            for genre in PromptGenre.allCases {
                if !hasValidPrompt(for: genre) {
                    do {
                        let stream = session.streamResponse(to: genre.metaPrompt)
                        var newPromptText = ""
                        for try await cumulativeText in stream {
                            newPromptText = cumulativeText
                        }
                        if !newPromptText.isEmpty {
                            storedPrompts[genre.rawValue] = PromptRecord(text: newPromptText, date: Date(), index: nil)
                            didGenerate = true
                        }
                    } catch {
                        // Fallback to hand-written prompt logic
                        let prompt = selectHandwrittenPrompt(for: genre)
                        storedPrompts[genre.rawValue] = prompt
                        didGenerate = true
                    }
                }
            }
        } else {
            // Fallback for iOS < 26.0
            generateHandwrittenPromptsIfNeeded()
        }
        #else
        // Fallback for non-FoundationModels
        generateHandwrittenPromptsIfNeeded()
        #endif

        if didGenerate {
            saveStoredPrompts()
        }
        isGenerating = false
    }

    private func generateHandwrittenPromptsIfNeeded() {
        var didGenerate = false
        for genre in PromptGenre.allCases {
            if !hasValidPrompt(for: genre) {
                let prompt = selectHandwrittenPrompt(for: genre)
                storedPrompts[genre.rawValue] = prompt
                didGenerate = true
            }
        }
        if didGenerate {
            saveStoredPrompts()
        }
    }

    private func selectHandwrittenPrompt(for genre: PromptGenre) -> PromptRecord {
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
        var seen = seenPromptIndices(for: genre)
        let availableIndices = Array(0..<prompts.count).filter { !seen.contains($0) }
        let chosenIndex: Int
        if availableIndices.isEmpty {
            // All prompts seen, reset
            seen = []
            chosenIndex = Int.random(in: 0..<prompts.count)
        } else {
            chosenIndex = availableIndices.randomElement() ?? 0
        }
        seen.insert(chosenIndex)
        saveSeenPromptIndices(seen, for: genre)
        return PromptRecord(text: prompts[chosenIndex], date: Date(), index: chosenIndex)
    }

    /// Retrieves the stored prompt for a given genre.
    /// Returns the locally stored or fallback prompt only; no iCloud syncing.
    func getPrompt(for genre: PromptGenre) -> String {
        if let record = storedPrompts[genre.rawValue], hasValidPrompt(for: genre) {
            return record.text
        }
        // Fallback: select a new prompt if none is stored
        let prompt = selectHandwrittenPrompt(for: genre)
        storedPrompts[genre.rawValue] = prompt
        saveStoredPrompts()
        return prompt.text
    }

    // MARK: - Cache Maintenance
    
    func clearAllPrompts() {
        storedPrompts = [:]
        userDefaults.removeObject(forKey: promptsKey)
        // Also clear seen prompt indices for all genres
        for genre in PromptGenre.allCases {
            resetSeenPromptIndices(for: genre)
        }
    }
} 
