import SwiftUI

struct GrammarTestView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var selectedGenre: PromptGenre = .basic
    @State private var rawPrompt: String = ""
    @State private var correctedPrompt: String = ""
    @State private var isGenerating = false
    @State private var testResults: [(rawPrompt: String, correctedPrompt: String, changed: Bool)] = []
    
    private let localGenerator = LocalPromptGenerator.shared
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Genre selection
                    Picker("Genre", selection: $selectedGenre) {
                        ForEach(PromptGenre.allCases, id: \.self) { genre in
                            Text(genre.rawValue).tag(genre)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom)
                    
                    // Generate button
                    Button {
                        Task {
                            await generatePrompt()
                        }
                    } label: {
                        Text("Generate Sample")
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .background(themeManager.currentTheme.button)
                            .foregroundColor(themeManager.currentTheme.buttonelement)
                            .cornerRadius(8)
                    }
                    .disabled(isGenerating)
                    
                    // Disable the bulk test button with explanation
                    Button {
                        // No functionality - disabled
                    } label: {
                        HStack {
                            Text("Run Bulk Test")
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                                .background(Color.gray.opacity(0.3))
                                .foregroundColor(Color.gray)
                                .cornerRadius(8)
                            
                            Text("(Disabled)")
                                .font(.caption)
                                .foregroundColor(Color.gray)
                        }
                    }
                    .disabled(true)
                    
                    // Current test
                    if !rawPrompt.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Raw Prompt:")
                                .font(.headline)
                                .foregroundColor(themeManager.currentTheme.title)
                            
                            Text(rawPrompt)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(themeManager.currentTheme.elementBackground)
                                .cornerRadius(8)
                                .foregroundColor(themeManager.currentTheme.text)
                            
                            Text("Grammar Checking Disabled")
                                .font(.headline)
                                .foregroundColor(themeManager.currentTheme.title)
                                .padding(.top, 8)
                            
                            Text("Grammar checking has been temporarily disabled. The feature will be reimplemented when Apple Intelligence provides more robust natural language processing capabilities.")
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(themeManager.currentTheme.elementBackground)
                                .cornerRadius(8)
                                .foregroundColor(themeManager.currentTheme.text)
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Grammar Test")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func generatePrompt() async {
        isGenerating = true
        defer { isGenerating = false }
        
        // Generate prompt with grammar check
        let result = await localGenerator.generatePromptWithGrammarCheck(for: selectedGenre)
        
        await MainActor.run {
            rawPrompt = result.raw
            correctedPrompt = result.corrected
        }
    }
    
    private func runBulkTest() async {
        // This function is no longer used, but kept for future reimplementation
        /*
        isGenerating = true
        defer { isGenerating = false }
        
        var results: [(rawPrompt: String, correctedPrompt: String, changed: Bool)] = []
        
        // Run 10 tests
        for _ in 0..<10 {
            let result = await localGenerator.generatePromptWithGrammarCheck(for: selectedGenre)
            results.append((result.raw, result.corrected, result.raw != result.corrected))
        }
        
        await MainActor.run {
            testResults = results
        }
        */
    }
}

#Preview {
    NavigationView {
        GrammarTestView()
            .environmentObject(ThemeManager())
    }
} 