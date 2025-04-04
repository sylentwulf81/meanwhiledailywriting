import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()
    let client: SupabaseClient

    private init() {
        guard let plistPath = Bundle.main.path(forResource: "SupabaseConfig", ofType: "plist"),
              let plistDict = NSDictionary(contentsOfFile: plistPath),
              let urlString = plistDict["SupabaseURL"] as? String,
              let anonKey = plistDict["SupabaseAnonKey"] as? String,
              let supabaseURL = URL(string: urlString)
        else {
            fatalError("Supabase configuration (SupabaseConfig.plist with SupabaseURL and SupabaseAnonKey) is missing or invalid.")
        }

        // Ensure URL and Key are not placeholder values
        if urlString == "YOUR_SUPABASE_URL" || anonKey == "YOUR_SUPABASE_ANON_KEY" {
            fatalError("Please replace placeholder values in SupabaseConfig.plist with your actual Supabase URL and anon key.")
        }
        
        self.client = SupabaseClient(supabaseURL: supabaseURL, supabaseKey: anonKey)
        print("Supabase client initialized.")
    }
    
    // Function to check if a user is an early supporter
    func isEarlySupporter(cloudKitRecordName: String) async -> Bool {
        do {
            let query = client.database
                .from("early_supporters") // Your table name
                .select() // Select all columns (or just the primary key)
                .eq("cloudkit_record_name", value: cloudKitRecordName) // Filter by the user's ID
                .limit(1) // We only need to know if one matching record exists
            
            // Execute the query - Supabase returns an array even for single record fetches
            let response: [EarlySupporterRecord] = try await query.execute().value

            // If the array is not empty, the user was found in the table
            let isSupporter = !response.isEmpty
            print("Supabase check for \(cloudKitRecordName): \(isSupporter ? "Found" : "Not found")")
            return isSupporter
        } catch {
            print("❌ Supabase error checking early supporter: \(error.localizedDescription)")
            return false // Default to false on error
        }
    }
}

// Helper struct to decode the response (even if we don't use the data)
// Make sure the property name matches your column name.
struct EarlySupporterRecord: Codable {
    let cloudkit_record_name: String
} 