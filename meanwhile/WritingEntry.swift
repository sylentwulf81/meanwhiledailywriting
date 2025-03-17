import Foundation
import CloudKit
import SwiftUI

// Cache DateFormatter for better performance
private let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    return formatter
}()

// Property wrapper for AppStorage that supports WritingMode
@propertyWrapper
struct WritingModeStorage {
    @AppStorage private var backingStorage: String
    
    init(wrappedValue: WritingEntry.WritingMode, _ key: String) {
        self._backingStorage = AppStorage(wrappedValue: wrappedValue.rawValue, key)
        // No need to set backingStorage again as it's now set properly through wrappedValue
    }
    
    var wrappedValue: WritingEntry.WritingMode {
        get {
            WritingEntry.WritingMode(rawValue: backingStorage) ?? .dailyHabit
        }
        set {
            backingStorage = newValue.rawValue
        }
    }
}

// Make the type indexable for CloudKit
final class WritingEntry: NSObject, Identifiable, Codable {
    static let modeDailyHabit = "dailyHabit"
    static let modeStoryteller = "storyteller"
    
    enum WritingMode: String, Codable, Equatable, Hashable {
        case dailyHabit
        case storyteller
        
        var displayName: String {
            switch self {
            case .dailyHabit: return "Daily Habit"
            case .storyteller: return "Storyteller"
            }
        }
        
        // Convert String to WritingMode
        init(_ stringValue: String) {
            self = WritingMode(rawValue: stringValue) ?? .dailyHabit
        }
        
        // Convert WritingMode to String
        var stringValue: String {
            return self.rawValue
        }
        
        // Static function to convert between String and WritingMode
        static func from(_ string: String) -> WritingMode {
            return WritingMode(rawValue: string) ?? .dailyHabit
        }
        
        // Check if a string matches this mode
        func matches(_ string: String) -> Bool {
            return self.rawValue == string
        }
    }
    
    let id: UUID
    var date: Date
    var prompt: String
    var content: String {
        didSet {
            // Optimize word count calculation for better performance
            let components = content.components(separatedBy: .whitespacesAndNewlines)
            self.wordCount = components.filter { !$0.isEmpty }.count
        }
    }
    private(set) var wordCount: Int
    var isFavorite: Bool
    var writingMode: WritingMode
    var isEditable: Bool { writingMode == .storyteller }
    
    init(id: UUID = UUID(),
         date: Date = Date(),
         prompt: String,
         content: String,
         isFavorite: Bool = false,
         writingMode: WritingMode = .dailyHabit) {
        self.id = id
        self.date = date
        self.prompt = prompt
        self.content = content
        self.wordCount = content.split(separator: " ").count
        self.isFavorite = isFavorite
        self.writingMode = writingMode
        super.init()
    }
    
    // Initialize from CloudKit record
    init?(from record: CKRecord) {
        self.id = UUID(uuidString: record.recordID.recordName) ?? UUID()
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
        super.init()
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
    
    // Required for Equatable
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? WritingEntry else { return false }
        return id == other.id
    }
    
    // Required for Hashable
    override var hash: Int {
        var hasher = Hasher()
        hasher.combine(id)
        return hasher.finalize()
    }
}

// Extension for array of entries
extension Array where Element == WritingEntry {
    // Function to check if there's an entry for today in Daily Habit mode
    func hasDailyHabitEntryForToday() -> Bool {
        let calendar = Calendar.current
        let today = Date()
        
        return self.contains { entry in
            let entryDate = entry.date
            return calendar.isDate(entryDate, inSameDayAs: today) && entry.writingMode == .dailyHabit
        }
    }
    
    // Get entries sorted by date (newest first)
    func sortedByDateDescending() -> [WritingEntry] {
        return self.sorted { $0.date > $1.date }
    }
    
    // Filter entries by writing mode
    func filterByMode(_ mode: WritingEntry.WritingMode) -> [WritingEntry] {
        return self.filter { $0.writingMode == mode }
    }
}
