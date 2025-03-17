import SwiftUI

struct ThemeSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    @State private var selectedThemeId: String = ""
    
    // Use fixed colors just for the UI elements (not the background)
    private let fixedTextColor = Color(hex: "#F7FAFC")       // Light text
    private let fixedTitleColor = Color(hex: "#FFFFFF")      // White for titles
    private let fixedAccentColor = Color(hex: "#90CDF4")     // Light blue accent
    
    var body: some View {
        ZStack {
            // Use the current theme's background instead of a fixed color
            themeManager.currentTheme.background
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: themeManager.currentTheme.id) // Animate background changes
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Select a theme for your writing experience")
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.text) // Use theme text color
                        .opacity(0.9)
                        .padding(.horizontal)
                        .animation(.easeInOut(duration: 0.3), value: themeManager.currentTheme.id) // Animate text color changes
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(themeManager.availableThemes, id: \.id) { theme in
                            ThemeCard(
                                theme: theme,
                                isSelected: theme.id == selectedThemeId,
                                onSelect: {
                                    withAnimation(.easeInOut(duration: 0.3)) { // Add animation to theme change
                                        selectedThemeId = theme.id
                                        themeManager.setTheme(id: theme.id)
                                    }
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
        .navigationTitle("Themes")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedThemeId = themeManager.currentTheme.id
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Done") {
                    dismiss()
                }
                .foregroundColor(fixedAccentColor)
            }
        }
        // Override colorScheme based on the current theme
        .preferredColorScheme(themeManager.currentTheme.preferredColorScheme)
    }
}

struct ThemeCard: View {
    let theme: ThemeProtocol
    let isSelected: Bool
    let onSelect: () -> Void
    
    // Fixed light and dark representations for System theme preview
    private let systemLightBackground = Color(hex: "#FFFFFF")
    private let systemLightText = Color(hex: "#000000")
    private let systemDarkBackground = Color(hex: "#1A1A1A")
    private let systemDarkText = Color(hex: "#FFFFFF")
    private let systemAccent = Color.blue
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 8) {
                // Theme preview
                ZStack {
                    // Special case for System Default theme to prevent it from changing
                    if theme.id == "system" {
                        // Create a split preview showing both light and dark modes
                        HStack(spacing: 0) {
                            // Light mode half
                            systemLightBackground
                                .overlay(
                                    VStack(spacing: 8) {
                                        Text("Light")
                                            .font(.caption)
                                            .foregroundColor(systemLightText)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        
                                        Spacer()
                                        
                                        HStack {
                                            Spacer()
                                            Text("Aa")
                                                .font(.caption)
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 2)
                                                .background(systemAccent)
                                                .foregroundColor(.white)
                                                .cornerRadius(4)
                                        }
                                    }
                                    .padding(8)
                                )
                            
                            // Dark mode half
                            systemDarkBackground
                                .overlay(
                                    VStack(spacing: 8) {
                                        Text("Dark")
                                            .font(.caption)
                                            .foregroundColor(systemDarkText)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        
                                        Spacer()
                                        
                                        HStack {
                                            Spacer()
                                            Text("Aa")
                                                .font(.caption)
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 2)
                                                .background(systemAccent)
                                                .foregroundColor(.white)
                                                .cornerRadius(4)
                                        }
                                    }
                                    .padding(8)
                                )
                        }
                        .frame(height: 100)
                        .cornerRadius(12)
                    } else {
                        // Normal preview for other themes
                        theme.background
                            .frame(height: 100)
                            .cornerRadius(12)
                        
                        VStack(spacing: 8) {
                            // Sample title
                            Text("Title")
                                .font(.headline)
                                .foregroundColor(theme.title)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // Sample text
                            Text("Sample text")
                                .font(.subheadline)
                                .foregroundColor(theme.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // Sample button
                            HStack {
                                Spacer()
                                Text("Button")
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(theme.button)
                                    .foregroundColor(theme.buttonelement)
                                    .cornerRadius(4)
                            }
                        }
                        .padding(8)
                    }
                }
                
                // Theme name - adapt to current theme
                Text(theme.displayName)
                    .font(.subheadline)
                    .foregroundColor(Color.primary) // Use dynamic system color
                    .padding(.horizontal, 4)
            }
            .padding(4)
            .background(isSelected ? Color.primary.opacity(0.1) : Color.clear) // Subtle highlight
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.primary : Color.clear, lineWidth: 2)
            )
            .animation(.easeInOut(duration: 0.2), value: isSelected) // Animate selection changes
        }
        .buttonStyle(ScaleButtonStyle()) // Custom button style with animation
    }
}

// Custom button style that adds a subtle scale animation
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

#Preview {
    NavigationView {
        ThemeSelectionView()
            .environmentObject(ThemeManager())
    }
} 