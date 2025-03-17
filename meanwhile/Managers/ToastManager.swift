import SwiftUI
import Combine
import UIKit

// Enum to differentiate between toast types
enum ToastType: Identifiable {
    case achievement(WritingMilestone)
    
    var id: String {
        switch self {
        case .achievement(let milestone):
            return "achievement_\(milestone.id)_\(Date().timeIntervalSince1970)"
        }
    }
}

class ToastManager: ObservableObject {
    static let shared = ToastManager()
    
    // Queue for storing multiple toast notifications
    @Published var toastQueue: [ToastType] = []
    
    // Maximum number of toasts to show at once
    private let maxVisibleToasts = 3
    
    // For haptic feedback
    private var cancellables = Set<AnyCancellable>()
    private let feedbackGenerator = UINotificationFeedbackGenerator()
    
    private init() {
        // Listen for achievement unlocked notifications
        NotificationCenter.default
            .publisher(for: Notification.Name("AchievementUnlocked"))
            .receive(on: RunLoop.main)
            .sink { [weak self] notification in
                self?.handleAchievementUnlocked(notification)
            }
            .store(in: &cancellables)
    }
    
    private func handleAchievementUnlocked(_ notification: Notification) {
        guard let achievementId = notification.userInfo?["achievementId"] as? String else {
            return
        }
        
        // Find the milestone based on the ID
        let milestone = findMilestone(withId: achievementId)
        
        if let milestone = milestone {
            // Prepare and trigger haptic feedback
            feedbackGenerator.prepare()
            
            // Add to toast queue
            enqueueToast(.achievement(milestone))
            
            // Trigger haptic feedback
            feedbackGenerator.notificationOccurred(.success)
        }
    }
    
    private func findMilestone(withId id: String) -> WritingMilestone? {
        // Check all milestone categories
        let allMilestones = WritingMilestone.allMilestones
        return allMilestones.first { $0.id == id }
    }
    
    // Method to manually show an achievement toast (for testing)
    func showAchievementToast(milestone: WritingMilestone) {
        // Prepare and trigger haptic feedback
        feedbackGenerator.prepare()
        
        // Add to toast queue
        enqueueToast(.achievement(milestone))
        
        // Trigger haptic feedback
        feedbackGenerator.notificationOccurred(.success)
    }
    
    // Add a toast to the queue
    private func enqueueToast(_ toast: ToastType) {
        withAnimation {
            toastQueue.append(toast)
        }
    }
    
    // Remove a toast from the queue
    func removeToast(_ toast: ToastType) {
        withAnimation {
            toastQueue.removeAll { $0.id == toast.id }
        }
    }
}

// SwiftUI View modifier to add toasts to any view
struct ToastViewModifier: ViewModifier {
    @ObservedObject private var toastManager = ToastManager.shared
    
    func body(content: Content) -> some View {
        ZStack {
            content
            
            if !toastManager.toastQueue.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    
                    // Show up to maxVisibleToasts at once
                    ForEach(toastManager.toastQueue.prefix(3)) { toast in
                        Group {
                            if case .achievement(let milestone) = toast {
                                AchievementToast(
                                    milestone: milestone,
                                    toast: toast
                                )
                            }
                        }
                    }
                }
                .transition(.move(edge: .bottom))
                .zIndex(100) // Ensure it's above all other content
                .padding(.bottom, 16)
            }
        }
    }
}

// Extension to make the modifier easier to use
extension View {
    func withToasts() -> some View {
        self.modifier(ToastViewModifier())
    }
} 