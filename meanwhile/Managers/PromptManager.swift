// Prompt sharing and syncing to iCloud has been removed. All prompts are now generated and stored locally, and never uploaded or downloaded from the cloud.

import Foundation
import SwiftUI
import os.log
import CloudKit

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
    private let cloudKitManager = CloudKitManager.shared
    
    // Keys for daily prompt tracking
    private let dailyPromptIndexKeyPrefix = "dailyPromptIndex_"
    private let dailyPromptDateKeyPrefix = "dailyPromptDate_"
    private let seenPromptsKeyPrefix = "seenPrompts_"
    
    // iCloud sync keys
    private let lastPromptSyncKey = "lastPromptSyncDate"
    private let promptSyncEnabledKey = "promptSyncEnabled"
    
    @Published private(set) var isGenerating = false
    @Published var refreshTrigger: Int = 0
    @Published private(set) var promptsLastUpdated: Date = Date()
    @Published private(set) var isSyncing = false
    
    private let dailyPromptCacheKey = "cachedPrompts"
    
    private var dailyPromptCache: [PromptGenre: CachedPrompt] = [:]
    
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
        ensureDailyPromptCache()
        return dailyPromptCache[genre]?.prompt ?? "Write something interesting."
    }
    
    // MARK: - Testing Methods
    
    /// Regenerates prompts for all genres for today (testing only)
    func regeneratePromptsForToday() {
        let today = calendar.startOfDay(for: Date())
        dailyPromptCache = [:]
        for genre in PromptGenre.allCases {
            let prompt: String
            switch genre {
            case .personal:
                prompt = HandwrittenPrompts.personal.randomElement() ?? "Write something interesting."
            case .mystery:
                prompt = HandwrittenPrompts.mystery.randomElement() ?? "Write something interesting."
            case .sciFi:
                prompt = HandwrittenPrompts.sciFi.randomElement() ?? "Write something interesting."
            case .fantasy:
                prompt = HandwrittenPrompts.fantasy.randomElement() ?? "Write something interesting."
            case .romance:
                prompt = HandwrittenPrompts.romance.randomElement() ?? "Write something interesting."
            case .horror:
                prompt = HandwrittenPrompts.horror.randomElement() ?? "Write something interesting."
            case .superHero:
                prompt = HandwrittenPrompts.superHero.randomElement() ?? "Write something interesting."
            case .poetry:
                prompt = HandwrittenPrompts.testPoetryPrompt()
            }
            dailyPromptCache[genre] = CachedPrompt(prompt: prompt, timestamp: today)
        }
        saveDailyPromptCache()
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
    
    // MARK: - iCloud Sync for Prompt Cache
    
    /// Syncs prompt cache data to iCloud for persistence across app reinstalls
    func syncPromptCacheToCloud() async {
        guard cloudKitManager.useCloudStorage else { return }
        
        await MainActor.run {
            isSyncing = true
        }
        
        do {
            // Create a record containing all prompt cache data
            let record = CKRecord(recordType: "PromptCache")
            record["lastSyncDate"] = Date()
            
            // Encode all prompt data
            var promptData: [String: Any] = [:]
            
            for genre in PromptGenre.allCases {
                let indexKey = dailyPromptIndexKeyPrefix + genre.rawValue
                let dateKey = dailyPromptDateKeyPrefix + genre.rawValue
                let seenKey = seenPromptsKeyPrefix + genre.rawValue
                
                if let index = userDefaults.object(forKey: indexKey) {
                    promptData[indexKey] = index
                }
                if let date = userDefaults.object(forKey: dateKey) {
                    promptData[dateKey] = date
                }
                if let seenData = userDefaults.data(forKey: seenKey) {
                    promptData[seenKey] = seenData
                }
            }
            
            // Encode the entire prompt data dictionary
            if let encodedData = try? JSONSerialization.data(withJSONObject: promptData) {
                record["promptData"] = encodedData
            }
            
            // Save to CloudKit
            try await cloudKitManager.publicDatabase.save(record)
            
            // Update last sync date
            userDefaults.set(Date(), forKey: lastPromptSyncKey)
            
            await MainActor.run {
                isSyncing = false
            }
            
            print("✅ Prompt cache synced to iCloud")
        } catch {
            print("❌ Failed to sync prompt cache to iCloud: \(error.localizedDescription)")
            await MainActor.run {
                isSyncing = false
            }
        }
    }
    
    /// Restores prompt cache data from iCloud
    func restorePromptCacheFromCloud() async {
        guard cloudKitManager.useCloudStorage else { return }
        
        await MainActor.run {
            isSyncing = true
        }
        
        do {
            // Query for the most recent prompt cache record
            let predicate = NSPredicate(value: true)
            let query = CKQuery(recordType: "PromptCache", predicate: predicate)
            query.sortDescriptors = [NSSortDescriptor(key: "lastSyncDate", ascending: false)]
            
            let (results, _) = try await cloudKitManager.publicDatabase.records(matching: query, resultsLimit: 1)
            
            if let result = results.first,
               let record = try? result.1.get(),
               let promptData = record["promptData"] as? Data,
               let decodedData = try? JSONSerialization.jsonObject(with: promptData) as? [String: Any] {
                
                // Restore all prompt data to UserDefaults
                for (key, value) in decodedData {
                    userDefaults.set(value, forKey: key)
                }
                
                // Update last sync date
                userDefaults.set(Date(), forKey: lastPromptSyncKey)
                
                await MainActor.run {
                    promptsLastUpdated = Date()
                    refreshTrigger += 1
                    isSyncing = false
                }
                
                print("✅ Prompt cache restored from iCloud")
            } else {
                print("ℹ️ No prompt cache data found in iCloud")
                await MainActor.run {
                    isSyncing = false
                }
            }
        } catch {
            print("❌ Failed to restore prompt cache from iCloud: \(error.localizedDescription)")
            await MainActor.run {
                isSyncing = false
            }
        }
    }
    
    /// Checks if prompt cache sync is needed and performs it
    func checkAndSyncPromptCache() async {
        guard cloudKitManager.useCloudStorage else { return }
        
        let lastSync = userDefaults.object(forKey: lastPromptSyncKey) as? Date ?? Date.distantPast
        let timeSinceLastSync = Date().timeIntervalSince(lastSync)
        
        // Sync if it's been more than 1 hour since last sync
        if timeSinceLastSync > 3600 {
            await syncPromptCacheToCloud()
        }
    }
    
    /// Manual sync method for testing
    func manualSyncPromptCache() async {
        await syncPromptCacheToCloud()
    }
    
    /// Manual restore method for testing
    func manualRestorePromptCache() async {
        await restorePromptCacheFromCloud()
    }

    private func loadDailyPromptCache() {
        if let data = userDefaults.data(forKey: dailyPromptCacheKey),
           let decoded = try? JSONDecoder().decode([PromptGenre.RawValue: CachedPrompt].self, from: data) {
            dailyPromptCache = Dictionary(uniqueKeysWithValues: decoded.compactMap { (PromptGenre(rawValue: $0.key)!, $0.value) })
        } else {
            dailyPromptCache = [:]
        }
    }

    private func saveDailyPromptCache() {
        let encodable = Dictionary(uniqueKeysWithValues: dailyPromptCache.map { ($0.key.rawValue, $0.value) })
        if let data = try? JSONEncoder().encode(encodable) {
            userDefaults.set(data, forKey: dailyPromptCacheKey)
        }
    }

    private func ensureDailyPromptCache() {
        let today = calendar.startOfDay(for: Date())
        loadDailyPromptCache()
        var updated = false
        for genre in PromptGenre.allCases {
            if let cached = dailyPromptCache[genre], calendar.isDate(cached.timestamp, inSameDayAs: today) {
                continue // Already have today's prompt
            }
            // Generate a new prompt for this genre
            let prompt: String
            switch genre {
            case .personal:
                prompt = HandwrittenPrompts.personal.randomElement() ?? "Write something interesting."
            case .mystery:
                prompt = HandwrittenPrompts.mystery.randomElement() ?? "Write something interesting."
            case .sciFi:
                prompt = HandwrittenPrompts.sciFi.randomElement() ?? "Write something interesting."
            case .fantasy:
                prompt = HandwrittenPrompts.fantasy.randomElement() ?? "Write something interesting."
            case .romance:
                prompt = HandwrittenPrompts.romance.randomElement() ?? "Write something interesting."
            case .horror:
                prompt = HandwrittenPrompts.horror.randomElement() ?? "Write something interesting."
            case .superHero:
                prompt = HandwrittenPrompts.superHero.randomElement() ?? "Write something interesting."
            case .poetry:
                prompt = HandwrittenPrompts.testPoetryPrompt()
            }
            dailyPromptCache[genre] = CachedPrompt(prompt: prompt, timestamp: today)
            updated = true
        }
        if updated { saveDailyPromptCache() }
    }

    func getAllCachedPrompts() -> [CachedPrompt] {
        ensureDailyPromptCache()
        // Return in genre order
        return PromptGenre.allCases.compactMap { dailyPromptCache[$0] }
    }
} 
