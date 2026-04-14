import SwiftUI

// MARK: - FocusRingView

/// Animated focus/exposure indicator that appears at the tap location.
struct FocusRingView: View {
    let position: CGPoint
    let isVisible: Bool

    @State private var scale: CGFloat = 1.4
    @State private var opacity: Double = 0

    var body: some View {
        ZStack {
            // Outer square ring (classic camera focus box)
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.yellow, lineWidth: 1.5)
                .frame(width: 72, height: 72)
                .scaleEffect(scale)
                .opacity(opacity)

            // Corner accents
            cornerAccents
        }
        .position(position)
        .onChange(of: isVisible) { visible in
            if visible {
                scale = 1.4
                opacity = 0
                withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
                    scale = 1.0
                    opacity = 1.0
                }
                // Fade out after a moment
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation(.easeOut(duration: 0.4)) {
                        opacity = 0
                    }
                }
            }
        }
    }

    private var cornerAccents: some View {
        ZStack {
            // Top-left
            cornerStroke(rotation: 0)
            // Top-right
            cornerStroke(rotation: 90)
            // Bottom-right
            cornerStroke(rotation: 180)
            // Bottom-left
            cornerStroke(rotation: 270)
        }
        .frame(width: 72, height: 72)
        .scaleEffect(scale)
        .opacity(opacity)
    }

    private func cornerStroke(rotation: Double) -> some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 12))
            path.addLine(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: 12, y: 0))
        }
        .stroke(Color.yellow, lineWidth: 2.5)
        .frame(width: 72, height: 72)
        .rotationEffect(.degrees(rotation), anchor: .center)
    }
}
