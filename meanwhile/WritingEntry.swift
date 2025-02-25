//
//  WritingEntry.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/23/25.
//

// struct: defines a custom data type
// import:

import Foundation

// main
// Identifiable - allows Swift to uniquely identify each entry in lists
// Codable - allows entries to be saved and recalled

struct WritingEntry: Identifiable, Codable {
    // unique post id
    let id: UUID
    // current date
    let date: Date
    // will be the daily prompt generated locally at first
    // TODO replace with ChatGPT api generated prompts
    let prompt: String
    // holds user inputted text
    let content: String
    // current word count
    let wordCount: Int
    
    init(prompt: String, content: String) {
         self.id = UUID()
         self.date = Date()
         self.prompt = prompt
         self.content = content
         self.wordCount = content.split(separator: " ").count
     }
}


