import SwiftUI

struct ThemeSelectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var selectedThemeId: String = ""
    
    var body: some View {
        ZStack {
            // Use theme manager's effective theme
            themeManager.effectiveTheme.background
                .ignoresSafeArea()
            
            VStack {
                ScrollView {
                    scrollViewContent
                }
                
                // Add Apply button if in preview mode
                if themeManager.isPreviewMode {
                    Button {
                        Task {
                            do {
                                try await themeManager.applyPreviewedTheme()
                                // No dismissal needed here anymore
                            } catch {
                                print("Error applying theme: \(error)")
                            }
                        }
                    } label: {
                        Text("Apply Theme")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(themeManager.effectiveTheme.accent)
                            .foregroundColor(themeManager.effectiveTheme.buttonelement)
                            .cornerRadius(10)
                    }
                    .padding()
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .animation(.easeInOut, value: themeManager.isPreviewMode)
                }
            }
            // Add animation for theme changes to the container VStack
            .animation(.easeInOut, value: themeManager.effectiveTheme.id)
        }
        .navigationTitle("Themes")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Store initial theme selection
            selectedThemeId = themeManager.currentTheme.id
            // Ensure preview is off when first appearing
            if themeManager.isPreviewMode {
                themeManager.cancelPreview()
            }
        }
        // Add onDisappear to cancel preview if user navigates back
        .onDisappear {
            if themeManager.isPreviewMode {
                themeManager.cancelPreview()
            }
        }
    }
    
    private var scrollViewContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Select a theme for your writing experience")
                .font(.subheadline)
                .foregroundColor(themeManager.effectiveTheme.text)
                .opacity(0.9)
                .padding(.horizontal)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(themeManager.availableThemes, id: \.id) { theme in
                    ThemeCard(
                        theme: theme,
                        isSelected: theme.id == selectedThemeId,
                        isPremium: false,
                        onSelect: {
                            handleThemeSelection(theme)
                        }
                    )
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
    }
    
    private func handleThemeSelection(_ theme: ThemeProtocol) {
        // Use the ThemeManager's preview functionality
        themeManager.previewTheme(theme)
        
        // Update selected theme ID for UI (Remove animation)
        selectedThemeId = theme.id
    }
}

struct ThemeCard: View {
    let theme: ThemeProtocol
    let isSelected: Bool
    let isPremium: Bool
    let onSelect: () -> Void
    
    // Fixed light and dark representations for System theme preview
    private let systemLightBackground = Color(hex: "#FFFFFF")
    private let systemLightText = Color(hex: "#000000")
    private let systemDarkBackground = Color(hex: "#1A1A1A")
    private let systemDarkText = Color(hex: "#FFFFFF")
    private let systemAccent = Color.blue
    
    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 0) {
                if theme.id == "system" {
                    // Special preview for System theme showing both light and dark
                    VStack(spacing: 0) {
                        // Light mode preview
                        systemLightBackground
                            .frame(height: 50)
                            .overlay(
                                Text("Aa")
                                    .foregroundColor(systemLightText)
                            )
                        
                        // Dark mode preview
                        systemDarkBackground
                            .frame(height: 50)
                            .overlay(
                                Text("Aa")
                                    .foregroundColor(systemDarkText)
                            )
                    }
                    .cornerRadius(12)
                } else {
                    // Normal preview for other themes
                    ZStack(alignment: .topTrailing) {
                        VStack(spacing: 0) {
                            // Theme preview area with proper background
                            theme.background
                                .frame(height: 100)
                                .overlay(
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(theme.displayName)
                                            .font(.headline)
                                            .foregroundColor(theme.title)
                                        
                                        Text("Sample text")
                                            .font(.subheadline)
                                            .foregroundColor(theme.text)
                                        
                                        Spacer()
                                        
                                        HStack {
                                            Spacer()
                                            Text("Button")
                                                .font(.caption)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(theme.button)
                                                .foregroundColor(theme.buttonelement)
                                                .cornerRadius(6)
                                        }
                                    }
                                    .padding()
                                )
                        }
                        .background(theme.background)
                        
                        // Premium theme indicator
                        if isPremium {
                            ZStack {
                                Image(systemName: "lock.fill")
                                    .font(.caption)
                                    .foregroundColor(theme.accent.opacity(0.8))
                            }
                            .padding(8)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? theme.accent : Color.primary.opacity(0.1), lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(ScaleButtonStyle())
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
            .environmentObject(ThemeManager.shared)
    }
} 