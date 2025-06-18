import SwiftUI
import FoundationModels // Assuming this is the correct framework name based on documentation

@available(iOS 26.0, *) // Fictional OS version based on user context
struct PromptGenerationTestView: View {
    
    @State private var selectedGenre: PromptGenre = .personal
    @State private var generatedPrompt: String = "Your generated prompt will appear here."
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var systemStatus: String = "Checking system availability..."
    
    // Hold a reference to the session
    private let session = LanguageModelSession()
    
    var body: some View {
        Form {
            Section(header: Text("System Status")) {
                Text(systemStatus)
                    .foregroundColor(systemStatus.contains("Ready") ? .green : .orange)
                    .font(.caption)
            }
            
            Section(header: Text("Prompt Generation")) {
                Picker("Genre", selection: $selectedGenre) {
                    ForEach(PromptGenre.allCases) { genre in
                        Text(genre.rawValue).tag(genre)
                    }
                }
                
                Button(action: generatePrompt) {
                    HStack {
                        Text("Generate Prompt")
                        if isLoading {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(isLoading || !systemStatus.contains("Ready"))
            }
            
            Section(header: Text("Result")) {
                if let errorMessage = errorMessage {
                    Text("Error: \(errorMessage)")
                        .foregroundColor(.red)
                } else {
                    Text(generatedPrompt)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Prompt Generation Test")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            checkSystemAvailability()
        }
    }
    
    private func checkSystemAvailability() {
        Task {
            let systemModel = SystemLanguageModel.default
            
            await MainActor.run {
                switch systemModel.availability {
                case .available:
                    self.systemStatus = "✅ Ready to use Foundation Models"
                case .unavailable(.appleIntelligenceNotEnabled):
                    self.systemStatus = "⚠️ Apple Intelligence is not enabled. Enable it in Settings > Apple Intelligence & Siri"
                case .unavailable(.deviceNotEligible):
                    self.systemStatus = "❌ Device is not capable of using Apple Intelligence"
                case .unavailable(.modelNotReady):
                    self.systemStatus = "⏳ Model is being downloaded. Please wait..."
                case .unavailable(_):
                    self.systemStatus = "❌ Foundation Models unavailable"
                }
            }
        }
    }
    
    private func generatePrompt() {
        isLoading = true
        errorMessage = nil
        
        Task {
            // Double-check availability before attempting to use
            let systemModel = SystemLanguageModel.default
            guard systemModel.isAvailable else {
                await MainActor.run {
                    self.errorMessage = "Foundation Models not available. Check system status above."
                    self.isLoading = false
                }
                return
            }
            
            do {
                // Use the correct LanguageModelSession API and stream the response.
                let stream = session.streamResponse(to: selectedGenre.metaPrompt)
                
                // Clear the previous prompt
                await MainActor.run {
                    self.generatedPrompt = ""
                }
                
                for try await partialResponse in stream {
                    await MainActor.run {
                        self.generatedPrompt = partialResponse
                    }
                }
                
            } catch {
                await MainActor.run {
                    // Provide more detailed error messages
                    if error.localizedDescription.contains("voucher_get_current_persona_originator_info") {
                        self.errorMessage = "System error: Please ensure Apple Intelligence is enabled in Settings and try restarting the app."
                    } else {
                        self.errorMessage = "Error: \(error.localizedDescription)"
                    }
                }
            }
            
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
}

#Preview {
    // This preview will not work unless the FoundationModels framework is available
    // and correctly configured in the project.
    NavigationView {
        if #available(iOS 26.0, *) {
            PromptGenerationTestView()
        } else {
            Text("This view requires iOS 26 or later.")
        }
    }
} 