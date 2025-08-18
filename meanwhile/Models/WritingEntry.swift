import Foundation
import CloudKit
import SwiftUI

// Cache DateFormatter for better performance
private let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    return formatter
}()

// Removed WritingModeStorage property wrapper

// Make the type indexable for CloudKit and conform to standard protocols
final class WritingEntry: Identifiable, Codable, Equatable, Hashable {
    // Removed static string constants
    // static let modeDailyHabit = "dailyHabit"
    // static let modeStoryteller = "storyteller"
    
    enum WritingMode: String, Codable, Equatable, Hashable, CaseIterable {
        case dailyHabit
        case storyteller
        case freewrite
        
        var displayName: String {
            switch self {
            case .dailyHabit: return "Daily Habit"
            case .storyteller: return "Storyteller"
            case .freewrite: return "Freewrite"
            }
        }
        
        // Removed redundant helpers, rely on rawValue and standard initializer
    }
    
    let id: UUID
    var date: Date
    var prompt: String
    var content: String {
        didSet {
            let components = content.components(separatedBy: .whitespacesAndNewlines)
            self.wordCount = components.filter { !$0.isEmpty }.count
        }
    }
    private(set) var wordCount: Int
    var isFavorite: Bool
    var writingMode: WritingMode
    var genre1: String?
    var isEditable: Bool { writingMode == .storyteller || writingMode == .freewrite }
    
    init(id: UUID = UUID(),
         date: Date = Date(),
         prompt: String,
         content: String,
         isFavorite: Bool = false,
         writingMode: WritingMode = .dailyHabit,
         genre1: String? = nil) {
        self.id = id
        self.date = date
        self.prompt = prompt
        // Initialize wordCount to 0 first
        self.wordCount = 0
        self.isFavorite = isFavorite
        self.writingMode = writingMode
        self.genre1 = genre1
        // Set content last so didSet can properly calculate word count
        self.content = content
    }
    
    // Initialize from CloudKit record
    init?(from record: CKRecord) {
        guard let recordIDUUID = UUID(uuidString: record.recordID.recordName) else { return nil }
        self.id = recordIDUUID
        guard let date = record["date"] as? Date,
              let prompt = record["prompt"] as? String,
              let content = record["content"] as? String,
              let wordCount = record["wordCount"] as? Int,
              let isFavorite = record["isFavorite"] as? Bool,
              let writingModeString = record["writingMode"] as? String else {
            return nil
        }
        
        self.date = date
        self.prompt = prompt
        self.content = content
        self.wordCount = wordCount
        self.isFavorite = isFavorite
        self.writingMode = WritingMode(rawValue: writingModeString) ?? .dailyHabit
        self.genre1 = record["genre1"] as? String
        // No super.init() needed as we don't inherit from NSObject anymore
    }
    
    // Function to determine if entry can be edited (only storyteller entries)
    func canEdit() -> Bool {
        return isEditable
    }
    
    // Helper function for display formatting
    func formattedDate() -> String {
        return dateFormatter.string(from: date)
    }
    
    // Get display name for the writing mode tag
    func writingModeDisplayName() -> String {
        return writingMode.displayName
    }
    
    // Method to recalculate word count (useful for fixing existing entries)
    func recalculateWordCount() {
        let components = content.components(separatedBy: .whitespacesAndNewlines)
        self.wordCount = components.filter { !$0.isEmpty }.count
    }
    
    // Equatable conformance (synthesized by Swift)
    static func == (lhs: WritingEntry, rhs: WritingEntry) -> Bool {
        return lhs.id == rhs.id
    }
    
    // Hashable conformance (synthesized by Swift)
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// Extension for array of entries
extension Array where Element == WritingEntry {
    // Removed hasDailyHabitEntryForToday() - use ViewModel version
    
    // Get entries sorted by date (newest first)
    func sortedByDateDescending() -> [WritingEntry] {
        return self.sorted { $0.date > $1.date }
    }
    
    // Filter entries by writing mode
    func filterByMode(_ mode: WritingEntry.WritingMode) -> [WritingEntry] {
        return self.filter { $0.writingMode == mode }
    }
}
