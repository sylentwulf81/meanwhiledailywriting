import SwiftUI

extension View {
    // Shimmer effect for loading placeholders
    func shimmer(_ color: Color) -> some View {
        self.modifier(ShimmerEffect(color: color))
    }
    
    // Custom alert button styling to use theme colors
    func themedAlert<A: View, M: View>(
        _ title: Text,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View {
        self.alert(
            title,
            isPresented: isPresented,
            actions: {
                // Use theme-aware buttons via environment object
                actions()
            },
            message: message
        )
    }
}

// Shimmer effect modifier
struct ShimmerEffect: ViewModifier {
    let color: Color
    @State private var phase: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    color
                        .mask(
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(stops: [
                                            .init(color: .clear, location: phase - 0.5),
                                            .init(color: .white.opacity(0.7), location: phase),
                                            .init(color: .clear, location: phase + 0.5)
                                        ]),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                        .offset(x: -geo.size.width + (geo.size.width * 2 * phase))
                        .blendMode(.screen)
                }
            )
            .onAppear {
                withAnimation(Animation.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    self.phase = 1
                }
            }
    }
}

// Alert button style to use theme colors
struct ThemedButtonStyle: ButtonStyle {
    let foregroundColor: Color
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(foregroundColor)
    }
}

// Extension to style alert buttons globally using UIKit approach
extension UIApplication {
    static func setAlertButtonsColor(to color: UIColor) {
        UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = color
    }
} 