//
//  WritingViewModel.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/23/25.
//

import SwiftUI

class WritingViewModel: ObservableObject {
    @Published var entries: [WritingEntry] = []
    @Published var hasWrittenToday: Bool = false
    
    private let calendar = Calendar.current
    
    init() {
        loadEntries()  // loads saved entries when ViewModel is created
        updateWritingStatus() // updates whether user has written today
    }
    
    func updateWritingStatus() {
        // First, check if there's a stored date in UserDefaults
        if let storedDate = UserDefaults.standard.object(forKey: "todaysPromptDate") as? Date {
            // If the stored date is today, check entries
            if calendar.isDateInToday(storedDate) {
                guard let lastEntry = entries.first else {
                    hasWrittenToday = false
                    return
                }
                
                // Check if the last entry matches the stored date
                hasWrittenToday = calendar.isDate(lastEntry.date, inSameDayAs: storedDate)
            } else {
                // Stored date is not today, so reset writing status
                hasWrittenToday = false
            }
        } else {
            // No stored date, so assume not written
            hasWrittenToday = false
        }
    }
    
    func saveEntry(prompt: String, content: String) {
        let entry = WritingEntry(prompt: prompt, content: content)
        entries.insert(entry, at: 0)
        print("Saving new entry - Prompt: \(prompt)")
        print("Content: \(content)")
        print("Total entries now: \(entries.count)")
        saveEntries()
        updateWritingStatus()
    }
    
    private func saveEntries() {
        if let encoded = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(encoded, forKey: "entries")
        }
    }
    
    private func loadEntries() {
        if let data = UserDefaults.standard.data(forKey: "entries"),
           let decoded = try? JSONDecoder().decode([WritingEntry].self, from: data) {
            entries = decoded
            print("Loaded \(entries.count) entries")
        } else {
            print("No entries found in UserDefaults")
        }
    }
    
}

