import SwiftUI

struct PromptCacheView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var cachedPrompts: [CachedPrompt] = []
    
    var body: some View {
        List {
            if cachedPrompts.isEmpty {
                Section {
                    Text("No cached prompts found")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                }
            } else {
                ForEach(Array(cachedPrompts.enumerated()), id: \.offset) { index, prompt in
                    Section(header: Text("Prompt \(index + 1)")) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(prompt.prompt)
                                .foregroundColor(themeManager.effectiveTheme.text)
                                .padding(.bottom, 4)
                            
                            HStack {
                                Text("Created: \(formatDate(prompt.timestamp))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Spacer()
                                
                                Text("Used: \(prompt.usageCount) times")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Cached Prompts")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadCachedPrompts()
        }
    }
    
    private func loadCachedPrompts() {
        // Load cached prompts from UserDefaults
        if let data = UserDefaults.standard.data(forKey: "cachedPrompts"),
           let prompts = try? JSONDecoder().decode([CachedPrompt].self, from: data) {
            cachedPrompts = prompts
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationView {
        PromptCacheView()
            .environmentObject(ThemeManager())
    }
} 