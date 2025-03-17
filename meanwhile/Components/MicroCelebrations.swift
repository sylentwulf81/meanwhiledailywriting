import SwiftUI

struct MicroCelebration: View {
    let wordCount: Int
    @State private var isAnimating = false
    @State private var showText = false
    @State private var particleScale: CGFloat = 0.1
    @State private var particleOpacity: CGFloat = 0
    
    // Celebration thresholds
    private let milestones = [100, 250, 500, 750, 1000]
    
    // Check if current word count just crossed a milestone
    private var milestone: Int? {
        milestones.first { wordCount == $0 }
    }
    
    var body: some View {
        ZStack {
            // Only show celebration if we're at a milestone
            if let milestone = milestone {
                // Particles
                ZStack {
                    ForEach(0..<16) { i in
                        Particle(angle: .degrees(Double(i) * 22.5))
                            .foregroundColor(particleColor(for: i))
                    }
                }
                .scaleEffect(particleScale)
                .opacity(particleOpacity)
                
                // Achievement text
                VStack {
                    Text("\(milestone) words")
                        .font(.system(.title3, design: .rounded))
                        .bold()
                    
                    Text(achievementText(for: milestone))
                        .font(.system(.subheadline, design: .rounded))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                .opacity(showText ? 1 : 0)
                .scaleEffect(showText ? 1 : 0.8)
            }
        }
        .onChange(of: wordCount) { oldValue, newValue in
            // Check if we've just hit a milestone
            if milestones.contains(newValue) && !milestones.contains(oldValue) {
                triggerCelebration()
            }
        }
        .onAppear {
            // For the MicroCelebrationTesterView, we want to automatically
            // trigger the celebration when it appears if there's a milestone
            if milestone != nil && !isAnimating {
                triggerCelebration()
            }
        }
    }
    
    private func triggerCelebration() {
        // Reset states to initial
        isAnimating = true
        particleScale = 0.1
        particleOpacity = 1
        showText = false
        
        // Start particles animation
        withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) {
            particleScale = 1.2
        }
        
        // Fade particles
        withAnimation(.easeOut(duration: 1.5).delay(0.5)) {
            particleOpacity = 0
        }
        
        // Show text with slight delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                showText = true
            }
        }
        
        // Reset after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            withAnimation {
                showText = false
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                isAnimating = false
            }
        }
    }
    
    private func particleColor(for index: Int) -> Color {
        let colors: [Color] = [.blue, .purple, .pink, .orange, .yellow, .green, .red, .indigo]
        return colors[index % colors.count]
    }
    
    private func achievementText(for milestone: Int) -> String {
        switch milestone {
        case 100:
            return "Great start!"
        case 250:
            return "You're on a roll!"
        case 500:
            return "Halfway to 1000!"
        case 750:
            return "Keep going!"
        case 1000:
            return "Incredible milestone!"
        default:
            return "Keep writing!"
        }
    }
    
    // Function to manually trigger celebration (for testing)
    func manuallyTrigger() {
        triggerCelebration()
    }
}

// Individual particle for the celebration effect
struct Particle: View {
    var angle: Angle
    
    var body: some View {
        Circle()
            .frame(width: 12, height: 12)
            .offset(x: 60)
            .shadow(color: .black.opacity(0.2), radius: 1, x: 0, y: 1)
            .rotationEffect(angle)
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.2).ignoresSafeArea()
        MicroCelebration(wordCount: 100)
    }
} 