import Foundation
import SwiftUI

@MainActor
class GuideCompletionManager: ObservableObject {
    static let shared = GuideCompletionManager()
    private let userDefaults = UserDefaults.standard
    private let completedGuidesKey = "completedGuides"
    private let completedSubsectionsKey = "completedSubsections"
    
    @Published private(set) var completedGuides: Set<UUID> = []
    @Published private(set) var completedSubsections: Set<UUID> = []
    
    private init() {
        loadCompletedGuides()
        loadCompletedSubsections()
    }
    
    private func loadCompletedGuides() {
        if let data = userDefaults.data(forKey: completedGuidesKey),
           let decoded = try? JSONDecoder().decode(Set<UUID>.self, from: data) {
            completedGuides = decoded
        }
    }
    
    private func loadCompletedSubsections() {
        if let data = userDefaults.data(forKey: completedSubsectionsKey),
           let decoded = try? JSONDecoder().decode(Set<UUID>.self, from: data) {
            completedSubsections = decoded
        }
    }
    
    private func saveCompletedGuides() {
        if let encoded = try? JSONEncoder().encode(completedGuides) {
            userDefaults.set(encoded, forKey: completedGuidesKey)
        }
    }
    
    private func saveCompletedSubsections() {
        if let encoded = try? JSONEncoder().encode(completedSubsections) {
            userDefaults.set(encoded, forKey: completedSubsectionsKey)
        }
    }
    
    func markGuideAsCompleted(_ guideId: UUID) {
        completedGuides.insert(guideId)
        saveCompletedGuides()
    }
    
    func markSubsectionAsCompleted(_ subsectionId: UUID) {
        completedSubsections.insert(subsectionId)
        saveCompletedSubsections()
        checkAndCompleteGuide(for: subsectionId)
    }
    
    func isGuideCompleted(_ guideId: UUID) -> Bool {
        return completedGuides.contains(guideId)
    }
    
    func isSubsectionCompleted(_ subsectionId: UUID) -> Bool {
        return completedSubsections.contains(subsectionId)
    }
    
    func clearCompletedGuides() {
        completedGuides.removeAll()
        completedSubsections.removeAll()
        saveCompletedGuides()
        saveCompletedSubsections()
    }
    
    private func checkAndCompleteGuide(for subsectionId: UUID) {
        guard let guide = GuideData.guides.first(where: { $0.subsections.contains(where: { $0.id == subsectionId }) }) else {
            return
        }
        
        let allSubsectionsCompleted = guide.subsections.allSatisfy { subsection in
            isSubsectionCompleted(subsection.id)
        }
        
        if allSubsectionsCompleted {
            markGuideAsCompleted(guide.id)
        }
    }
} 