import SwiftUI

struct BetaTesterThankYouView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Badge Icon
                    Image(systemName: "star.bubble.fill")
                        .font(.system(size: 64))
                        .foregroundColor(themeManager.currentTheme.accent)
                    
                    // Title
                    Text("Thank You!")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.text)
                    
                    // Message
                    Text("You're one of our first supporters, and that means the world to us. Your early feedback and support will help shape Meanwhile into something truly special.")
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    // Benefits Section
                    VStack(spacing: 16) {
                        Text("Your Benefits")
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.text)
                        
                        BenefitRow(icon: "crown.fill", text: "Full Premium Access")
                        BenefitRow(icon: "wand.and.stars", text: "AI-Powered Features")
                        BenefitRow(icon: "paintpalette.fill", text: "All Premium Themes")
                    }
                    .padding()
                    .background(themeManager.currentTheme.elementBackground)
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Achievement Badge
                    VStack(spacing: 12) {
                        Text("Achievement Unlocked!")
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.text)
                        
                        Image(systemName: "star.bubble.fill")
                            .font(.system(size: 32))
                            .foregroundColor(themeManager.currentTheme.accent)
                        
                        Text("Early Supporter")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(themeManager.currentTheme.text)
                        
                        Text("One of the first to believe in Meanwhile")
                            .font(.subheadline)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    .padding()
                    .background(themeManager.currentTheme.elementBackground)
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .background(themeManager.currentTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct BenefitRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let icon: String
    let text: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(themeManager.currentTheme.accent)
                .frame(width: 24)
            
            Text(text)
                .font(.body)
                .foregroundColor(themeManager.currentTheme.text)
            
            Spacer()
        }
    }
}

#Preview {
    BetaTesterThankYouView()
        .environmentObject(ThemeManager.shared)
} 