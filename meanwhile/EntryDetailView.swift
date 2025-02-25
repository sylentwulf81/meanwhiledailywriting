//
//  EntryDetailView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/22/25.
//

import SwiftUI

struct EntryDetailView: View {
    let entry: WritingEntry
    @State private var isSharePresented = false
    @State private var showDeleteAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Prompt section
                    Text("Prompt")
                        .font(.headline)
                    Text(entry.prompt)
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    
                    // Content section
                    Text("Your Writing")
                        .font(.headline)
                    Text(entry.content)
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    
                    // Date section
                    Text("Written on: \(entry.date.formatted(date: .long, time: .omitted))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }
            .navigationTitle("Entry Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        // Set the alert state to true to show it
                        showDeleteAlert = true
                    }) {
                        // This is the button's appearance - you might want an icon here
                        Image(systemName: "trash")
                        // Or if you prefer text:
                        // Text("Delete")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        isSharePresented = true
                    }) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .sheet(isPresented: $isSharePresented) {
                ShareView(itemsToShare: [entry.content])
            }
            .alert("Not Available", isPresented: $showDeleteAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Delete function not yet implemented")
            }
        }
    }
}
