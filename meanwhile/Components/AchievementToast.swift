import SwiftUI
import UIKit

struct AchievementToast: View {
    let milestone: WritingMilestone
    let toast: ToastType
    
    @State private var offset: CGFloat = 100
    @State private var opacity: Double = 0
    @State private var timeRemaining: Double = 5.0
    @State private var timer: Timer? = nil
    
    // Add notification feedback generator
    private let feedbackGenerator = UINotificationFeedbackGenerator()
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: milestone.iconName)
                .font(.system(size: 28))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.accentColor)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                // Title
                Text("Achievement Unlocked!")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                // Description
                Text(milestone.name)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Progress indicator and close button
            VStack(spacing: 4) {
                // Close button
                Button(action: {
                    dismissToast()
                }) {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(4)
                }
                
                // Circular progress bar
                ZStack {
                    Circle()
                        .stroke(
                            Color.secondary.opacity(0.3),
                            lineWidth: 2
                        )
                        .frame(width: 20, height: 20)
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(timeRemaining / 5.0))
                        .stroke(
                            Color.accentColor,
                            style: StrokeStyle(
                                lineWidth: 2,
                                lineCap: .round
                            )
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 20, height: 20)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
        .offset(y: offset)
        .opacity(opacity)
        .onAppear {
            // Prepare the haptic feedback generator
            feedbackGenerator.prepare()
            
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                offset = 0
                opacity = 1
            }
            
            // Create and start the timer that updates every 0.1 seconds
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                if timeRemaining > 0.1 {
                    timeRemaining -= 0.1
                } else {
                    dismissToast()
                }
            }
            
            // Trigger subtle haptic feedback
            feedbackGenerator.notificationOccurred(.success)
        }
        .onDisappear {
            // Clean up the timer when the view disappears
            timer?.invalidate()
            timer = nil
        }
    }
    
    private func dismissToast() {
        // Stop the timer
        timer?.invalidate()
        timer = nil
        
        withAnimation(.easeOut(duration: 0.5)) {
            offset = 100
            opacity = 0
        }
        
        // Remove from queue after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            ToastManager.shared.removeToast(toast)
        }
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.2).ignoresSafeArea()
        
        VStack {
            Spacer()
            
            let testMilestone = WritingMilestone(
                id: "preview_achievement",
                name: "Early Bird",
                description: "Write before 9 AM",
                category: .special,
                requirement: 1,
                iconName: "sunrise.fill"
            )
            
            let toast = ToastType.achievement(testMilestone)
            
            AchievementToast(
                milestone: testMilestone,
                toast: toast
            )
        }
    }
} 