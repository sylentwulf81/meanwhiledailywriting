import Foundation
import SwiftUI
import os.log

@MainActor
class PromptManager: ObservableObject {
    static let shared = PromptManager()
    private let calendar = Calendar.current
    private let userDefaults = UserDefaults.standard
    private let promptsKey = "dailyPrompts"
    private let cacheKey = "promptCache"
    private let localGenerator = LocalPromptGenerator.shared
    private let cloudKitManager = CloudKitManager.shared
    private let limitManager = DeepSeekLimitManager.shared
    private let logger = Logger(subsystem: "com.meanwhile.app", category: "PromptManager")
    
    @Published private(set) var currentPrompts: [PromptGenre: DailyPrompt] = [:]
    @Published private(set) var isGenerating = false
    
    private var promptCache: [PromptGenre: [CachedPrompt]] = [:]
    private var usedPromptIds: Set<String> = []
    private let maxCacheSize = 5
    private let cacheExpirationInterval: TimeInterval = 24 * 60 * 60 // 24 hours
    
    private init() {
        self.isGenerating = false
        loadStoredPrompts()
        loadCache()
    }
    
    // MARK: - Cache Management
    
    private func loadCache() {
        if let data = userDefaults.data(forKey: cacheKey),
           let decoded = try? JSONDecoder().decode([PromptGenre: [CachedPrompt]].self, from: data) {
            promptCache = decoded
        }
    }
    
    private func saveCache() {
        if let encoded = try? JSONEncoder().encode(promptCache) {
            userDefaults.set(encoded, forKey: cacheKey)
        }
    }
    
    private func getValidCachedPrompt(from cachedPrompts: [CachedPrompt]) -> CachedPrompt? {
        let now = Date()
        
        // Filter out expired prompts
        let validPrompts = cachedPrompts.filter { cached in
            let isNotExpired = now.timeIntervalSince(cached.timestamp) < cacheExpirationInterval
            let isNotUsed = !usedPromptIds.contains(cached.prompt.text)
            return isNotExpired && isNotUsed
        }
        
        // Return the least used valid prompt
        return validPrompts.min(by: { $0.usageCount < $1.usageCount })
    }
    
    private func updateCache(with prompt: GeneratedPrompt, for genre: PromptGenre) {
        var currentCache = promptCache[genre] ?? []
        
        // Add new prompt to cache
        let newCachedPrompt = CachedPrompt(
            prompt: prompt,
            timestamp: Date(),
            usageCount: 0
        )
        
        currentCache.append(newCachedPrompt)
        
        // Remove oldest if we exceed cache size
        if currentCache.count > maxCacheSize {
            currentCache.sort { $0.timestamp < $1.timestamp }
            currentCache.removeFirst()
        }
        
        promptCache[genre] = currentCache
        saveCache()
    }
    
    // MARK: - Public Interface
    
    func getPrompt(for genre: PromptGenre) async -> String {
        // Check cache first
        if let cachedPrompts = promptCache[genre],
           let validPrompt = getValidCachedPrompt(from: cachedPrompts) {
            usedPromptIds.insert(validPrompt.prompt.text)
            return validPrompt.prompt.text
        }
        
        // Generate new prompt
        let generatedPrompt = await generateNewPrompt(for: genre)
        updateCache(with: generatedPrompt, for: genre)
        usedPromptIds.insert(generatedPrompt.text)
        
        return generatedPrompt.text
    }
    
    func getPromptWithSource(for genre: PromptGenre) async throws -> (text: String, isAI: Bool) {
        // Check cache first
        if let cachedPrompts = promptCache[genre],
           let validPrompt = getValidCachedPrompt(from: cachedPrompts) {
            usedPromptIds.insert(validPrompt.prompt.text)
            return (validPrompt.prompt.text, validPrompt.prompt.source == .ai)
        }
        
        // Generate new prompt
        let generatedPrompt = await generateNewPrompt(for: genre)
        updateCache(with: generatedPrompt, for: genre)
        usedPromptIds.insert(generatedPrompt.text)
        
        return (generatedPrompt.text, generatedPrompt.source == .ai)
    }
    
    func preloadPrompts(for genre: PromptGenre) async {
        let currentCount = promptCache[genre]?.count ?? 0
        let neededCount = maxCacheSize - currentCount
        
        guard neededCount > 0 else { return }
        
        logger.info("Preloading \(neededCount) prompts for genre: \(genre.rawValue)")
        
        for _ in 0..<neededCount {
            if let prompt = try? await generateNewPrompt(for: genre) {
                updateCache(with: prompt, for: genre)
            }
        }
    }
    
    // MARK: - Private Helpers
    
    private func generateNewPrompt(for genre: PromptGenre) async -> GeneratedPrompt {
        // Try AI generation first
        if let aiPrompt = try? await generateAIPrompt(for: genre) {
            return aiPrompt
        }
        
        // Fall back to local generation
        return await localGenerator.generateLocalPromptFallback(for: genre)
    }
    
    private func generateAIPrompt(for genre: PromptGenre) async throws -> GeneratedPrompt {
        guard limitManager.canGenerateAIPrompt() else {
            throw NSError(domain: "PromptManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "AI limit reached"])
        }
        
        return try await localGenerator.generatePrompt(for: genre)
    }
    
    // MARK: - Cache Maintenance
    
    func clearCache() {
        promptCache.removeAll()
        usedPromptIds.removeAll()
        saveCache()
    }
    
    func refreshCache() async {
        clearCache()
        for genre in PromptGenre.allCases {
            await preloadPrompts(for: genre)
        }
    }
    
    // MARK: - Legacy Support
    
    private func shouldRefreshPrompts() -> Bool {
        guard let lastUpdate = lastUpdateDate else { return true }
        return !Calendar.current.isDate(lastUpdate, inSameDayAs: Date())
    }
    
    private var lastUpdateDate: Date? {
        get { userDefaults.object(forKey: "lastUpdateDate") as? Date }
        set { userDefaults.set(newValue, forKey: "lastUpdateDate") }
    }
    
    private func savePrompts() {
        if let encoded = try? JSONEncoder().encode(currentPrompts) {
            userDefaults.set(encoded, forKey: promptsKey)
        }
    }
    
    private func loadStoredPrompts() {
        if let data = userDefaults.data(forKey: promptsKey),
           let decoded = try? JSONDecoder().decode([PromptGenre: DailyPrompt].self, from: data) {
            currentPrompts = decoded
            lastUpdateDate = Date()
        }
    }
    
    // For testing and preview purposes
    func clearPrompts() async {
        currentPrompts.removeAll()
        userDefaults.removeObject(forKey: promptsKey)
    }
} 
