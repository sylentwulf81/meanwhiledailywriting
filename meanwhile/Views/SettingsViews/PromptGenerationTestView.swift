import SwiftUI
import FoundationModels

@available(iOS 26.0, *)
struct PromptGenerationTestView: View {
    
    enum PromptGenre: String, CaseIterable, Identifiable {
        case dreamy = "Dreamy"
        case basic = "Basic"
        var id: String { self.rawValue }
    }
    
    // State to hold the generated prompt and any status messages
    @State private var generatedText: String = "Tap the button to generate a prompt."
    @State private var statusMessage: String = ""
    @State private var isGenerating: Bool = false
    @State private var selectedGenre: PromptGenre = .dreamy

    var body: some View {
        VStack(spacing: 20) {
            Text("Prompt Generation Test")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            // Display area for the generated prompt
            ScrollView {
                Text(generatedText)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
            }
            
            // Status message area
            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Picker("Prompt Genre", selection: $selectedGenre) {
                ForEach(PromptGenre.allCases) { genre in
                    Text(genre.rawValue).tag(genre)
                }
            }
            .pickerStyle(.segmented)
            
            // Button to trigger the prompt generation
            Button(action: {
                Task {
                    await generatePrompt()
                }
            }) {
                if isGenerating {
                    ProgressView()
                } else {
                    Text("Generate Prompt")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isGenerating)
            
        }
        .padding()
        .navigationTitle("Foundation Models Test")
        .onAppear(perform: checkModelAvailability)
    }
    
    // The @Generable struct for our desired output
    @Generable
    struct AIGeneratedPrompt {
        @Guide(description: "A thoughtful and engaging writing prompt, 50-70 words long.")
        var promptText: String
    }
    
    private func checkModelAvailability() {
        if SystemLanguageModel.default.availability != .available {
            statusMessage = "On-device model is not available. Reason: \(SystemLanguageModel.default.availability)"
        } else {
            statusMessage = "On-device model is available."
        }
    }
    
    private func generatePrompt() async {
        isGenerating = true
        generatedText = ""
        statusMessage = "Generating..."
        
        // Ensure the model is available before proceeding
        guard SystemLanguageModel.default.availability == .available else {
            statusMessage = "Model is not available."
            isGenerating = false
            return
        }
        
        do {
            let instructions = "You are a creative writing assistant."
            let session = LanguageModelSession(instructions: instructions)
            
            let prompt: String
            switch selectedGenre {
            case .dreamy:
                prompt = "Generate a short, concise writing prompt in a Lynchian / Weird Fiction style."
            case .basic:
                prompt = "Generate a short, concise writing prompt that encourages the writer to self-reflect."
            }
            
            // Use the structured, @Generable response method
            let response = try await session.respond(to: prompt, generating: AIGeneratedPrompt.self)
            
            self.generatedText = response.content.promptText
            self.statusMessage = "Generation successful!"
            
        } catch {
            self.generatedText = "An error occurred during generation."
            self.statusMessage = "Error: \(error.localizedDescription)"
        }
        
        isGenerating = false
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        NavigationView {
            PromptGenerationTestView()
        }
    } else {
        Text("This view requires iOS 26+.")
    }
} 
