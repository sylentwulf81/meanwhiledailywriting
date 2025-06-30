import CloudKit
import SwiftUI

class CloudKitManager: ObservableObject {
    static let shared = CloudKitManager()
    private let container: CKContainer
    private let database: CKDatabase
    let publicDatabase: CKDatabase
    
    @AppStorage("useCloudStorage") var useCloudStorage: Bool = true
    // Preview mode removed
    @Published var lastSyncDate: Date?
    
    private func logCloudKitError(_ error: CKError, operation: String) {
        print("❌ CloudKit \(operation) error: \(error.localizedDescription) [Code: \(error.code.rawValue)]")
        if let retryAfter = error.userInfo[CKErrorRetryAfterKey] as? TimeInterval {
            print("⏳ Retry after (seconds): \(retryAfter)")
        }
        if let serverDescription = error.userInfo[NSLocalizedDescriptionKey] as? String {
            print("🔍 Server description: \(serverDescription)")
        }
        if let ckPartialErrors = error.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: Error] {
            print("📦 Partial errors:")
            for (itemID, err) in ckPartialErrors {
                print("    - Item: \(itemID), Error: \(err.localizedDescription)")
            }
        }
        if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
            print("🔎 Underlying error: \(underlying)")
            if let responseBody = underlying.userInfo["CKHTTPResponseBody"] as? String {
                print("📜 Response body: \(responseBody)")
            }
        }
        if let ckErrorServerResponse = error.userInfo["CKErrorServerResponse"] {
            print("📡 Server response: \(ckErrorServerResponse)")
        }
        print("--- End of CloudKit error details ---\n")
    }
    
    // Add nonisolated accessor to the shared instance
    nonisolated static var nonisolatedShared: CloudKitManager {
        return shared
    }
    
    private init() {
        // Use your app's container identifier
        container = CKContainer(identifier: "iCloud.marakagk.meanwhile")
        database = container.privateCloudDatabase
        publicDatabase = container.publicCloudDatabase
        
        // Initialize user ID
        Task {
            await initializeUserId()
        }
    }
    
    // Initialize or fetch user ID
    private func initializeUserId() async {
        // Check if we already have a user ID
        if let existingUserId = UserDefaults.standard.string(forKey: "userId") {
            print("✅ Using existing user ID: \(existingUserId)")
            return
        }
        
        do {
            // Try to get the CloudKit user record ID
            let recordID = try await container.userRecordID()
            let userId = recordID.recordName
            
            // Save the user ID
            UserDefaults.standard.set(userId, forKey: "userId")
            print("✅ Initialized new user ID: \(userId)")
        } catch {
            // If CloudKit is not available, generate a random UUID
            let fallbackId = UUID().uuidString
            UserDefaults.standard.set(fallbackId, forKey: "userId")
            print("⚠️ Using fallback user ID: \(fallbackId)")
        }
    }
    
    // Preview mode check removed - always return false for backward compatibility
    func isInPreviewMode() -> Bool {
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
            logCloudKitError(error, operation: "fetchChangedEntries")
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
        if let genre1 = entry.genre1 {
            record["genre1"] = genre1 as CKRecordValue
        } else {
            record["genre1"] = nil
        }
        
        do {
            let savedRecord = try await database.save(record)
            print("✅ Saved to iCloud: \(savedRecord.recordID.recordName)")
            lastSyncDate = Date()
        } catch let error as CKError {
            logCloudKitError(error, operation: "saveEntry")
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
            logCloudKitError(error, operation: "fetchEntries")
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
            if let genre1 = entry.genre1 {
                existingRecord["genre1"] = genre1 as CKRecordValue
            } else {
                existingRecord["genre1"] = nil
            }
            
            // Save the updated record
            try await database.save(existingRecord)
            print("✅ Updated entry in iCloud: \(recordID.recordName)")
            lastSyncDate = Date()
        } catch {
            print("⚠️ Creating new record for entry: \(entry.id.uuidString)")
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
        print("☁️ CloudKit: Saving record of type: \(record.recordType)")
        print("📊 Record fields: \(record.allKeys().map { "\($0): \(String(describing: record[$0]))" }.joined(separator: ", "))")
        
        do {
            let savedRecord = try await database.save(record)
            print("✅ CloudKit: Successfully saved record: \(record.recordType)")
            print("🔑 Record ID: \(savedRecord.recordID.recordName)")
            lastSyncDate = Date()
        } catch let error as CKError {
            logCloudKitError(error, operation: "saveRecord")
            throw error
        }
    }
    
    // Fetch records matching a query
    func fetchRecords(query: CKQuery) async throws -> [CKRecord] {
        print("🔍 CloudKit: Fetching records with query: \(query.recordType)")
        print("📋 Predicate: \(query.predicate)")
        
        do {
            let result = try await database.records(matching: query)
            let records = result.matchResults.compactMap { try? $0.1.get() }
            print("📥 CloudKit: Fetched \(records.count) records")
            
            for record in records {
                print("📄 Record ID: \(record.recordID.recordName)")
                print("📊 Fields: \(record.allKeys().map { "\($0): \(String(describing: record[$0]))" }.joined(separator: ", "))")
            }
            
            return records
        } catch let error as CKError {
            logCloudKitError(error, operation: "fetchRecords")
            throw error
        }
    }
    
    // MARK: - Shared Prompts
    
    // Check if a prompt already exists in the shared database
    func checkIfPromptExists(_ prompt: String, genre: PromptGenre) async throws -> Bool {
        guard useCloudStorage && !isInPreviewMode() else { return false }
        
        // Check for exact matches
        let exactPredicate = NSPredicate(format: "text == %@ AND genre == %@", prompt, genre.rawValue)
        let exactQuery = CKQuery(recordType: "SharedPrompt", predicate: exactPredicate)
        
        do {
            let (results, _) = try await publicDatabase.records(matching: exactQuery)
            if !results.isEmpty {
                print("📌 Found exact match for prompt in database")
                return true
            }
            
            // Also check for similar prompts (containing similar phrases)
            // Split the prompt and search for substantial fragments
            let words = prompt.components(separatedBy: .whitespacesAndNewlines)
            if words.count > 5 {
                // Create a phrase from first 5 words
                let searchPhrase = words[0..<5].joined(separator: " ")
                let similarPredicate = NSPredicate(format: "text CONTAINS %@ AND genre == %@", searchPhrase, genre.rawValue)
                let similarQuery = CKQuery(recordType: "SharedPrompt", predicate: similarPredicate)
                
                let (similarResults, _) = try await publicDatabase.records(matching: similarQuery)
                if !similarResults.isEmpty {
                    print("📌 Found similar prompt in database")
                    return true
                }
            }
            
            return false
        } catch let error as CKError {
            logCloudKitError(error, operation: "checkIfPromptExists")
            throw error
        }
    }
    
    // Save a prompt to the public database for sharing
    func saveSharedPrompt(_ prompt: String, genre: PromptGenre) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        // First check if the prompt already exists
        if try await checkIfPromptExists(prompt, genre: genre) {
            print("⚠️ Skipping save - prompt already exists in the database")
            return
        }
        
        let record = CKRecord(recordType: "SharedPrompt")
        record["text"] = prompt as CKRecordValue
        record["genre"] = genre.rawValue as CKRecordValue
        record["createdDate"] = Date() as CKRecordValue
        record["usageCount"] = 0 as CKRecordValue
        
        do {
            let savedRecord = try await publicDatabase.save(record)
            print("✅ Successfully saved shared prompt to public database: \(savedRecord.recordID.recordName)")
        } catch let error as CKError {
            logCloudKitError(error, operation: "saveSharedPrompt")
            throw error
        }
    }
    
    // Fetch shared prompts for a specific genre
    func fetchSharedPrompts(for genre: PromptGenre, limit: Int = 10) async throws -> [String] {
        guard useCloudStorage && !isInPreviewMode() else { return [] }
        
        let predicate = NSPredicate(format: "genre == %@", genre.rawValue)
        let query = CKQuery(recordType: "SharedPrompt", predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "usageCount", ascending: true)]
        
        do {
            let (results, _) = try await publicDatabase.records(matching: query, resultsLimit: limit)
            let prompts = results.compactMap { result -> String? in
                guard let record = try? result.1.get(),
                      let prompt = record["text"] as? String else {
                    return nil
                }
                return prompt
            }
            print("📥 Fetched \(prompts.count) shared prompts for genre: \(genre.rawValue)")
            return prompts
        } catch let error as CKError {
            logCloudKitError(error, operation: "fetchSharedPrompts")
            throw error
        }
    }
    
    // Increment usage count for a shared prompt
    func incrementPromptUsage(_ prompt: String) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        let predicate = NSPredicate(format: "text == %@", prompt)
        let query = CKQuery(recordType: "SharedPrompt", predicate: predicate)
        
        do {
            let (results, _) = try await publicDatabase.records(matching: query)
            if let record = try? results.first?.1.get() {
                let currentCount = (record["usageCount"] as? Int) ?? 0
                record["usageCount"] = (currentCount + 1) as CKRecordValue
                try await publicDatabase.save(record)
                print("✅ Incremented usage count for prompt")
            }
        } catch let error as CKError {
            logCloudKitError(error, operation: "incrementPromptUsage")
            throw error
        }
    }
    
    // MARK: - Achievement Management
    
    // Save achievement to CloudKit
    func saveAchievement(_ achievementId: String) async throws {
        guard useCloudStorage && !isInPreviewMode() else { return }
        
        // First try to fetch existing achievements record
        let predicate = NSPredicate(format: "userIdentifier == %@", "default")
        let query = CKQuery(recordType: "Achievements", predicate: predicate)
        
        do {
            let records = try await fetchRecords(query: query)
            var record: CKRecord
            var achievements: [String]
            
            if let existingRecord = records.first {
                // Update existing record
                record = existingRecord
                achievements = (existingRecord["unlockedAchievements"] as? [String]) ?? []
                achievements.append(achievementId)
            } else {
                // Create new record
                record = CKRecord(recordType: "Achievements")
                record["userIdentifier"] = "default" as CKRecordValue
                achievements = [achievementId]
            }
            
            // Update record with current achievements
            record["unlockedAchievements"] = achievements as CKRecordValue
            
            try await saveRecord(record)
            print("✅ Saved achievement to CloudKit: \(achievementId)")
        } catch {
            print("❌ CloudKit save achievement error: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Public Database Access
    
    /// Fetch records from the private database matching a given query
    func fetchRecordsFromPrivateDB(matching query: CKQuery) async throws -> (matchResults: [(CKRecord.ID, Result<CKRecord, Error>)], queryCursor: CKQueryOperation.Cursor?) {
        return try await database.records(matching: query)
    }
    
    // MARK: - Zone Management
    private func createPrivateZoneIfNeeded() async throws {
        // Implementation of createPrivateZoneIfNeeded method
    }
} 
