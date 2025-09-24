import SwiftUI

struct WordCountTipView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    let onDismiss: () -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Spacer()
                
                VStack(spacing: 20) {
                    // Icon
                    Image(systemName: "textformat.123")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 60)
                        .foregroundColor(themeManager.effectiveTheme.accent)
                    
                    // Title
                    Text("New: Genre-Specific Word Counts")
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                    // Description
                    VStack(alignment: .leading, spacing: 16) {
                        Text("We've updated the word count requirements to better match each genre:")
                            .font(.body)
                            .multilineTextAlignment(.leading)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("•")
                                Text("**Personal:** 100 words")
                                Spacer()
                            }
                            HStack {
                                Text("•")
                                Text("**Mystery, Sci-Fi, Fantasy, Romance, Horror, Super-Hero:** 75 words")
                                Spacer()
                            }
                            HStack {
                                Text("•")
                                Text("**Poetry:** 50 words")
                                Spacer()
                            }
                        }
                        .font(.body)
                        
                        Text("This makes it easier to write poetry while still encouraging substantial writing for longer-form genres.")
                            .font(.body)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                    }
                    .padding(.horizontal)
                }
                .padding(32)
                .frame(maxWidth: 500)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(themeManager.effectiveTheme.elementBackground)
                        .shadow(radius: 8)
                )
                .padding(.horizontal)
                
                Spacer()
                
                // Action buttons
                VStack(spacing: 12) {
                    Button("Got it!") {
                        onDismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    Button("Show me the genres") {
                        onDismiss()
                        // This will close the tip and the writing view will show the genre picker
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
            }
            .background(themeManager.effectiveTheme.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Skip") {
                        onDismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    WordCountTipView {
        // Preview dismiss action
    }
    .environmentObject(ThemeManager.shared)
} 