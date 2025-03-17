import CloudKit
import SwiftUI

class CloudKitManager: ObservableObject {
    static let shared = CloudKitManager()
    private let container: CKContainer
    private let database: CKDatabase
    
    @AppStorage("useCloudStorage") var useCloudStorage: Bool = true
    @AppStorage("isPreviewMode") private var isPreviewMode: Bool = false
    @AppStorage("isPreviewModeEnabled") private var isPreviewModeEnabled: Bool = false
    @Published var lastSyncDate: Date?
    
    // Add nonisolated accessor to the shared instance
    nonisolated static var nonisolatedShared: CloudKitManager {
        return shared
    }
    
    private init() {
        // Use your app's container identifier
        container = CKContainer(identifier: "iCloud.marakagk.meanwhile")
        database = container.privateCloudDatabase
    }
    
    // Public method to safely check if app is in preview mode
    func isInPreviewMode() -> Bool {
        // If either flag is true, consider it in preview mode
        let flagsActive = isPreviewMode || isPreviewModeEnabled
        
        // Always return true if flags are active to prevent any cloud operations
        if flagsActive {
            print("⚠️ Preview mode active: \(isPreviewMode ? "isPreviewMode" : "isPreviewModeEnabled") - skipping cloud operation")
            return true
        }
        
        return false
    }
    
    // Check if user is signed into iCloud
    func checkICloudStatus(completion: @escaping (Bool) -> Void) {
        container.accountStatus { status, error in
            DispatchQueue.main.async {
                switch status {
                case .available:
                    completion(true)
                default:
                    completion(false)
                }
            }
        }
    }
    
    // Initial fetch of all entries from CloudKit
    func performInitialSync() async throws -> [WritingEntry] {
        guard useCloudStorage && !isInPreviewMode() else { return [] }
        
        print("🔄 Starting initial sync with iCloud...")
        let entries = try await fetchEntries()
        lastSyncDate = Date()
        print("✅ Initial sync completed. Fetched \(entries.count) entries")
        return entries
    }
    
    // Fetch entries that have changed since last sync
    func fetchChangedEntries(since date: Date) async throws -> [WritingEntry] {
        guard useCloudStorage && !isInPreviewMode() else { return [] }
        
        let predicate = NSPredicate(format: "modificationDate >= %@", date as NSDate)
        let query = CKQuery(recordType: "WritingEntry", predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        
        do {
            let (results, _) = try await database.records(matching: query)
            let entries = results.compactMap { result -> WritingEntry? in
                guard let record = try? result.1.get() else { return nil }
                return WritingEntry(from: record)
            }
            print("📥 Fetched \(entries.count) changed entries since last sync")
            return entries
        } catch let error as CKError {
            print("❌ CloudKit fetch error: \(error.localizedDescription)")
            throw error
        }
    }
    
    // Save entry to CloudKit
    func saveEntry(_ entry: WritingEntry) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        let record = CKRecord(recordType: "WritingEntry", recordID: CKRecord.ID(recordName: entry.id.uuidString))
        record["date"] = entry.date as CKRecordValue
        record["prompt"] = entry.prompt as CKRecordValue
        record["content"] = entry.content as CKRecordValue
        record["wordCount"] = entry.wordCount as CKRecordValue
        record["isFavorite"] = entry.isFavorite as CKRecordValue
        record["writingMode"] = entry.writingMode.rawValue as CKRecordValue
        record["isEditable"] = entry.isEditable as CKRecordValue
        
        do {
            let savedRecord = try await database.save(record)
            print("✅ Successfully saved to iCloud: \(savedRecord.recordID.recordName)")
            print("📝 Entry content: \(String(describing: savedRecord["content"]))")
            lastSyncDate = Date()
        } catch let error as CKError {
            print("❌ CloudKit save error: \(error.localizedDescription)")
            throw error
        }
    }
    
    // Fetch all entries from CloudKit
    func fetchEntries() async throws -> [WritingEntry] {
        guard useCloudStorage && !isInPreviewMode() else { return [] }
        
        let query = CKQuery(recordType: "WritingEntry", predicate: NSPredicate(value: true))
        query.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        
        do {
            let (results, _) = try await database.records(matching: query)
            let entries = results.compactMap { result -> WritingEntry? in
                guard let record = try? result.1.get() else { return nil }
                return WritingEntry(from: record)
            }
            print("📥 Fetched \(entries.count) entries from iCloud")
            lastSyncDate = Date()
            return entries
        } catch let error as CKError {
            print("❌ CloudKit fetch error: \(error.localizedDescription)")
            if error.code == .serverRejectedRequest {
                print("Schema might not be set up correctly. Please verify CloudKit Console setup.")
            }
            throw error
        }
    }
    
    // Delete entry from CloudKit
    func deleteEntry(_ entry: WritingEntry) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        let recordID = CKRecord.ID(recordName: entry.id.uuidString)
        do {
            try await database.deleteRecord(withID: recordID)
            print("🗑️ Successfully deleted entry from iCloud: \(recordID.recordName)")
        } catch {
            print("❌ Failed to delete entry from iCloud: \(error.localizedDescription)")
            throw error
        }
    }
    
    // Update entry in CloudKit
    func updateEntry(_ entry: WritingEntry) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        // First try to fetch the existing record to ensure we update but don't overwrite
        let recordID = CKRecord.ID(recordName: entry.id.uuidString)
        
        do {
            // Try to fetch existing record first
            let existingRecord = try await database.record(for: recordID)
            
            // Update all fields with current values
            existingRecord["date"] = entry.date as CKRecordValue
            existingRecord["prompt"] = entry.prompt as CKRecordValue
            existingRecord["content"] = entry.content as CKRecordValue
            existingRecord["wordCount"] = entry.wordCount as CKRecordValue
            existingRecord["isFavorite"] = entry.isFavorite as CKRecordValue
            existingRecord["writingMode"] = entry.writingMode.rawValue as CKRecordValue
            existingRecord["isEditable"] = entry.isEditable as CKRecordValue
            
            // Save the updated record
            try await database.save(existingRecord)
            print("✅ Successfully updated entry in iCloud: \(recordID.recordName)")
            print("🌟 Favorite status: \(entry.isFavorite)")
            lastSyncDate = Date()
        } catch {
            print("⚠️ Record not found or error fetching, creating new record")
            // If record doesn't exist, create a new one
            try await saveEntry(entry)
        }
    }
    
    // Force restore from iCloud
    func forceRestoreFromCloud() async throws -> [WritingEntry] {
        guard useCloudStorage && !isInPreviewMode() else {
            print("❌ Cannot restore: Cloud storage is disabled or in preview mode")
            return []
        }
        
        print("🔄 Starting full restore from iCloud...")
        
        // Clear last sync date to force a full fetch
        lastSyncDate = nil
        
        do {
            let entries = try await fetchEntries()
            
            // Remove any potential duplicates based on content similarity
            let uniqueEntries = removeDuplicates(from: entries)
            
            if uniqueEntries.count < entries.count {
                print("🧹 Removed \(entries.count - uniqueEntries.count) duplicate entries during restore")
            }
            
            print("✅ Restore completed. Fetched \(uniqueEntries.count) unique entries from iCloud")
            lastSyncDate = Date()
            return uniqueEntries
        } catch {
            print("❌ Restore failed: \(error.localizedDescription)")
            throw error
        }
    }
    
    // Helper method to remove duplicates based on content
    private func removeDuplicates(from entries: [WritingEntry]) -> [WritingEntry] {
        var uniqueEntries: [WritingEntry] = []
        var seenContentMap: [String: Bool] = [:]
        
        for entry in entries {
            // Create a composite key from content, prompt and date
            let calendar = Calendar.current
            let dateString = calendar.dateComponents([.year, .month, .day], from: entry.date).description
            let compositeKey = "\(entry.content)_\(entry.prompt)_\(dateString)"
            
            if seenContentMap[compositeKey] == nil {
                seenContentMap[compositeKey] = true
                uniqueEntries.append(entry)
            } else {
                print("🔍 Found duplicate entry: \(entry.id)")
            }
        }
        
        return uniqueEntries
    }
    
    // Save preview data before entering preview mode
    func savePreviewData(_ entries: [WritingEntry]) {
        guard let encodedData = try? JSONEncoder().encode(entries) else { return }
        UserDefaults.standard.set(encodedData, forKey: "previewModeBackup")
    }
    
    // Restore preview data after exiting preview mode
    func restorePreviewData() -> [WritingEntry]? {
        guard let data = UserDefaults.standard.data(forKey: "previewModeBackup"),
              let entries = try? JSONDecoder().decode([WritingEntry].self, from: data) else {
            return nil
        }
        return entries
    }
    
    // Save a generic record to CloudKit
    func saveRecord(_ record: CKRecord) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        do {
            let savedRecord = try await database.save(record)
            print("✅ Successfully saved record to CloudKit: \(savedRecord.recordID.recordName)")
            lastSyncDate = Date()
        } catch let error as CKError {
            print("❌ CloudKit save error: \(error.localizedDescription)")
            throw error
        }
    }
    
    // Fetch records matching a query
    func fetchRecords(query: CKQuery) async throws -> [CKRecord] {
        guard useCloudStorage && !isInPreviewMode() else { return [] }
        
        do {
            let (results, _) = try await database.records(matching: query)
            let records = try results.map { try $0.1.get() }
            print("📥 Fetched \(records.count) records from CloudKit")
            lastSyncDate = Date()
            return records
        } catch let error as CKError {
            print("❌ CloudKit fetch error: \(error.localizedDescription)")
            throw error
        }
    }
} 