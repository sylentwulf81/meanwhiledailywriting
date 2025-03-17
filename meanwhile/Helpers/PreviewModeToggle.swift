//
//  PreviewModeToggle.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/27/25.
//

import SwiftUI

struct PreviewModeToggle: View {
    @ObservedObject var viewModel: WritingViewModel
    @AppStorage("isPreviewModeEnabled") var isPreviewModeEnabled: Bool = false
    @AppStorage("isPreviewMode") var isPreviewMode: Bool = false
    @State private var showingConfirmation = false
    
    var body: some View {
        Toggle(isOn: $isPreviewModeEnabled) {
            HStack {
                Image(systemName: "eye")
                    .foregroundColor(.blue)
                Text("Preview Mode")
            }
        }
        .onChange(of: isPreviewModeEnabled) { oldValue, newValue in
            if newValue {
                // Enable preview mode - show confirmation first
                showingConfirmation = true
            } else {
                // Sync system-wide preview mode
                isPreviewMode = false
                
                // Disable preview mode - restore user data
                Task {
                    await SeedData.clearSeedEntries(from: viewModel)
                }
            }
        }
        .onChange(of: isPreviewMode) { oldValue, newValue in
            // Keep these in sync (when developer toggle changes)
            if isPreviewModeEnabled != newValue {
                isPreviewModeEnabled = newValue
            }
        }
        .alert("Enable Preview Mode?", isPresented: $showingConfirmation) {
            Button("Cancel", role: .cancel) {
                isPreviewModeEnabled = false
            }
            Button("Enable") {
                // Sync system-wide preview mode
                isPreviewMode = true
                
                // Load seed data with backup of existing data
                Task {
                    // Ensure entries are loaded in the viewModel by explicitly refreshing
                    await SeedData.loadSeedEntries(into: viewModel)
                    // Update the UI to reflect the changes
                    await MainActor.run {
                        viewModel.refreshEntries()
                    }
                }
            }
        } message: {
            Text("This will populate your app with sample entries to demonstrate how it will look after regular use. Your existing entries will be preserved and restored when preview mode is disabled.")
        }
    }
}

// Preview provider
#Preview {
    PreviewModeToggle(viewModel: WritingViewModel())
        .padding()
}
