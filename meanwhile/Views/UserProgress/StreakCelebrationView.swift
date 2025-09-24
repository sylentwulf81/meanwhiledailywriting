import SwiftUI

struct StreakCelebrationView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let streakCount: Int
    let onDismiss: () -> Void
    
    @State private var showConfetti = false
    @State private var animateIn = false
    
    var body: some View {
        ZStack {
            // Background overlay
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    dismiss()
                }
            
            // Celebration card
            VStack(spacing: 20) {
                // Confetti effect
                if showConfetti {
                    ConfettiView()
                        .allowsHitTesting(false)
                }
                
                // Main content
                VStack(spacing: 16) {
                    // Icon and title
                    VStack(spacing: 12) {
                        Image(systemName: streakIcon)
                            .font(.system(size: 60))
                            .foregroundColor(streakColor)
                            .scaleEffect(animateIn ? 1.0 : 0.5)
                            .animation(.spring(response: 0.6, dampingFraction: 0.6), value: animateIn)
                        
                        Text(celebrationTitle)
                            .font(.title2)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                            .opacity(animateIn ? 1.0 : 0.0)
                            .animation(.easeInOut(duration: 0.5).delay(0.2), value: animateIn)
                    }
                    
                    // Message
                    Text(celebrationMessage)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                        .opacity(animateIn ? 1.0 : 0.0)
                        .animation(.easeInOut(duration: 0.5).delay(0.4), value: animateIn)
                    
                    // Stats
                    HStack(spacing: 20) {
                        StatBadge(
                            title: "Streak",
                            value: "\(streakCount)",
                            color: streakColor
                        )
                        
                        StatBadge(
                            title: "Words",
                            value: "\(estimatedWords)",
                            color: themeManager.effectiveTheme.accent
                        )
                    }
                    .opacity(animateIn ? 1.0 : 0.0)
                    .animation(.easeInOut(duration: 0.5).delay(0.6), value: animateIn)
                }
                .padding(24)
                .background(themeManager.effectiveTheme.elementBackground)
                .cornerRadius(16)
                .shadow(radius: 20)
                .scaleEffect(animateIn ? 1.0 : 0.8)
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: animateIn)
                
                // Action buttons
                VStack(spacing: 12) {
                    Button("Continue Writing") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    Button("Share Achievement") {
                        shareAchievement()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
                .opacity(animateIn ? 1.0 : 0.0)
                .animation(.easeInOut(duration: 0.5).delay(0.8), value: animateIn)
            }
            .padding(.horizontal, 20)
        }
        .onAppear {
            startCelebration()
        }
    }
    
    private var streakIcon: String {
        switch streakCount {
        case 7: return "flame.fill"
        case 30: return "crown.fill"
        case 100: return "star.fill"
        case 365: return "infinity"
        default: return "trophy.fill"
        }
    }
    
    private var streakColor: Color {
        switch streakCount {
        case 7: return .orange
        case 30: return .purple
        case 100: return .yellow
        case 365: return .green
        default: return themeManager.effectiveTheme.accent
        }
    }
    
    private var celebrationTitle: String {
        switch streakCount {
        case 7: return "Week Warrior! 🔥"
        case 30: return "Monthly Master! 👑"
        case 100: return "Century Club! ⭐"
        case 365: return "Year of Words! 🌟"
        default: return "Amazing Achievement! 🏆"
        }
    }
    
    private var celebrationMessage: String {
        switch streakCount {
        case 7: return "You've been writing for a whole week! Your consistency is building a powerful habit."
        case 30: return "A full month of daily writing! You're developing a remarkable creative discipline."
        case 100: return "100 days of writing! You're in an elite group of dedicated writers."
        case 365: return "A full year of daily writing! You've achieved what most people only dream of."
        default: return "Incredible dedication! You're building something truly special."
        }
    }
    
    private var estimatedWords: Int {
        // Rough estimate: 100 words per day average
        return streakCount * 100
    }
    
    private func startCelebration() {
        withAnimation(.easeInOut(duration: 0.3)) {
            animateIn = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            showConfetti = true
        }
    }
    
    private func dismiss() {
        withAnimation(.easeInOut(duration: 0.3)) {
            animateIn = false
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDismiss()
        }
    }
    
    private func shareAchievement() {
        let text = "I just achieved a \(streakCount)-day writing streak in Meanwhile! 📝✨"
        let activityVC = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController?.present(activityVC, animated: true)
        }
    }
}

struct StatBadge: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct ConfettiView: View {
    @State private var particles: [ConfettiParticle] = []
    
    var body: some View {
        ZStack {
            ForEach(particles) { particle in
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .position(particle.position)
                    .opacity(particle.opacity)
            }
        }
        .onAppear {
            createParticles()
        }
    }
    
    private func createParticles() {
        let colors: [Color] = [.red, .blue, .green, .yellow, .purple, .orange, .pink]
        
        for _ in 0..<50 {
            let particle = ConfettiParticle(
                position: CGPoint(
                    x: CGFloat.random(in: 0...UIScreen.main.bounds.width),
                    y: CGFloat.random(in: -100...0)
                ),
                color: colors.randomElement() ?? .blue,
                size: CGFloat.random(in: 4...12),
                opacity: Double.random(in: 0.6...1.0)
            )
            particles.append(particle)
        }
        
        // Animate particles falling
        withAnimation(.easeIn(duration: 3.0)) {
            for i in particles.indices {
                particles[i].position.y = UIScreen.main.bounds.height + 100
                particles[i].opacity = 0
            }
        }
    }
}

struct ConfettiParticle: Identifiable {
    let id = UUID()
    var position: CGPoint
    let color: Color
    let size: CGFloat
    var opacity: Double
}

#Preview {
    StreakCelebrationView(streakCount: 7) {}
        .environmentObject(ThemeManager.shared)
} 