//
//  WritingView.swift
//  meanwhile...
//
//  Created by Damien Lavizzo on 2/23/25.
//

import SwiftUI

// alternative solution example for view-independent func declaration
//func randomPrompt () -> String {
//    return promptArray.randomElement() ?? "Placeholder"
//}

/*
 these variables deprecated due to:
 variables defined within a View are reset every time the view is reloaded.
 View-scoped variables should only be used for values we don't need to persist between views / states
 */

//var hasPrompt: Bool = false;
//var todaysPrompt: String = "";

struct WritingView: View {
    @ObservedObject var viewModel: WritingViewModel
    @Environment(\.dismiss) var dismiss
    @State private var content = " "; // sets content to blank within this view
    
    // 'static' makes the function run independently of reliance on a View instance
    // alternate solution would be move func outside of view
    // key point: static methods can _only_ be run on a type, else error
    
    // If we don't have a prompt for the day, choose a random one from our array
    // then store it in userDefaults with key 'todaysPrompt'
    // then return that prompt
    
    static func randomPrompt() -> String {
        // check for stored date (from app init)
        if let storedDate = UserDefaults.standard.object(forKey: "todaysPromptDate") as? Date {
            // if we have a date and it matches todays date, use stored prompt
            if Calendar.current.isDateInToday(storedDate) {
                return UserDefaults.standard.string(forKey: "todaysPrompt") ?? "Placeholder"
            }
        }
        
        let newPrompt = promptArray.randomElement() ?? "Placeholder"
        UserDefaults.standard.set(newPrompt, forKey: "todaysPrompt")
        UserDefaults.standard.set(Date(), forKey: "todaysPromptDate")
        return newPrompt
    }
    
    public var wordCountDisplay = UserDefaults.standard.value(forKey: "dailyWordCount") as? Int ?? 100;
    
    
    
    // TODO currently a placeholder for dynamic prompts
    @State private var prompt = randomPrompt();
    
    var wordCount: Int {
        content.split(separator: " ").count
    };
    
    var body: some View {
        
        NavigationView {
            VStack(alignment: .leading, spacing: 16) { // render all views at once
                Text("Today's Date: \(Date().formatted(date: .long, time: .omitted))")
                
                Text(prompt)
                    .font(.headline)
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                
                TextEditor(text: $content)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(8)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                
                Text("Word count: \(wordCount)/\(wordCountDisplay)")
                    .foregroundColor(wordCount > wordCountDisplay ? .red : .primary)
            }
            .padding()
            .navigationTitle("Today's Writing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    
                    Button("Save") {
                        viewModel.saveEntry(prompt: prompt, content: content) //run saveEntry with following arguments
                        dismiss()
                    }
                    
                    .disabled(wordCount > wordCountDisplay || wordCount == 0)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss() // closes the current view with no changes to state
                    }
                }
            }
        }
    }
}
