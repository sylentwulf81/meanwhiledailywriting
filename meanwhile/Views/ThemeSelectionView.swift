import SwiftUI

struct ThemeSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var storeKitManager = StoreKitManager.shared
    @State private var selectedThemeId: String = ""
    @State private var showPremiumAlert = false
    @State private var showSubscriptionView = false
    
    // Use fixed colors just for the UI elements (not the background)
    private let fixedTextColor = Color(hex: "#F7FAFC")       // Light text
    private let fixedTitleColor = Color(hex: "#FFFFFF")      // White for titles
    private let fixedAccentColor = Color(hex: "#90CDF4")     // Light blue accent
    
    var body: some View {
        ZStack {
            // Use the current theme's background instead of a fixed color
            themeManager.currentTheme.background
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: themeManager.currentTheme.id)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Select a theme for your writing experience")
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.text)
                        .opacity(0.9)
                        .padding(.horizontal)
                        .animation(.easeInOut(duration: 0.3), value: themeManager.currentTheme.id)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(themeManager.availableThemes, id: \.id) { theme in
                            ThemeCard(
                                theme: theme,
                                isSelected: theme.id == selectedThemeId,
                                isPremium: themeManager.isPremiumTheme(theme.id),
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
        .preferredColorScheme(themeManager.currentTheme.preferredColorScheme)
        .alert("Premium Theme", isPresented: $showPremiumAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Subscribe") {
                showSubscriptionView = true
            }
        } message: {
            Text("This theme is available with a premium subscription.")
        }
        .sheet(isPresented: $showSubscriptionView) {
            SubscriptionView()
        }
    }
    
    private func handleThemeSelection(_ theme: ThemeProtocol) {
        Task {
            do {
                try await themeManager.setTheme(theme)
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        selectedThemeId = theme.id
                    }
                }
            } catch ThemeError.premiumRequired {
                await MainActor.run {
                    showPremiumAlert = true
                }
            } catch {
                print("Error setting theme: \(error)")
            }
        }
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
                                    .overlay(alignment: .topTrailing) {
                                        Image(systemName: "sparkle")
                                            .font(.system(size: 6))
                                            .foregroundColor(theme.accent)
                                            .offset(x: 2, y: -2)
                                    }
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
            .environmentObject(ThemeManager())
    }
} 