// import FoundationModels // TODO: Uncomment when FoundationModels becomes available
import SwiftUI
#if canImport(FoundationModels)
import FoundationModels
#endif

@available(iOS 26.0, *) // Fictional OS version based on user context
struct PromptGenerationTestView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var generatedPrompt: String = ""
    @State private var isGenerating: Bool = false
    @State private var selectedGenre: PromptGenre = .personal
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""
    @State private var systemStatus: String = "Checking..."
    @State private var errorMessage: String? = nil
    
    #if canImport(FoundationModels)
    // TODO: Uncomment when FoundationModels becomes available
    // private let session = LanguageModelSession()
    #endif
    
    var body: some View {
        Form {
            Section(header: Text("System Status")) {
                Text(systemStatus)
                    .foregroundColor(systemStatus.contains("Ready") ? .green : .orange)
                    .font(.caption)
            }
            
            Section(header: Text("Prompt Generation")) {
#if canImport(FoundationModels)
                Picker("Genre", selection: $selectedGenre) {
                    ForEach(PromptGenre.allCases) { genre in
                        Text(genre.rawValue).tag(genre)
                    }
                }
                
                Button(action: generatePrompt) {
                    HStack {
                        Text("Generate Prompt")
                        if isGenerating {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(isGenerating || !systemStatus.contains("Ready"))
#else
                Text("Prompt generation is not supported on this device/iOS version.")
                    .foregroundColor(.secondary)
#endif
            }
            
            Section(header: Text("Result")) {
#if canImport(FoundationModels)
                if let errorMessage = errorMessage {
                    Text("Error: \(errorMessage)")
                        .foregroundColor(.red)
                } else {
                    Text(generatedPrompt)
                        .foregroundColor(.secondary)
                }
#else
                Text("Prompt generation is not supported on this device/iOS version.")
                    .foregroundColor(.secondary)
#endif
            }
            
            Section(header: Text("Meta Prompt")) {
                Text(selectedGenre.metaPrompt)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(8)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(6)
            }
        }
        .navigationTitle("LLM Prompt Testing")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
#if canImport(FoundationModels)
            if #available(iOS 26.0, *) {
                checkSystemAvailability()
            } else {
                systemStatus = "❌ Foundation Models require iOS 26 or later"
            }
#else
            systemStatus = "❌ Foundation Models unavailable"
#endif
        }
    }
    
    private func checkSystemAvailability() {
#if canImport(FoundationModels)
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
#else
        systemStatus = "❌ Foundation Models unavailable"
#endif
    }
    
    private func generatePrompt() {
#if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            isGenerating = true
            errorMessage = nil
            
            Task {
                // Double-check availability before attempting to use
                let systemModel = SystemLanguageModel.default
                guard systemModel.isAvailable else {
                    await MainActor.run {
                        self.errorMessage = "Foundation Models not available. Check system status above."
                        self.isGenerating = false
                    }
                    return
                }
                
                do {
                    let session = LanguageModelSession()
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
                    self.isGenerating = false
                }
            }
        } else {
            errorMessage = "Prompt generation requires iOS 26 or later."
        }
#else
        errorMessage = "Prompt generation is not supported on this device/iOS version."
#endif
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