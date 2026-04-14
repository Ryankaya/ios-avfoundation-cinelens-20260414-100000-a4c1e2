import SwiftUI

// MARK: - ShutterButton

struct ShutterButton: View {
    let isCapturing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                // Outer ring
                Circle()
                    .stroke(Color.white, lineWidth: 3)
                    .frame(width: 78, height: 78)

                // Inner disc
                Circle()
                    .fill(isCapturing ? Color.white.opacity(0.4) : Color.white)
                    .frame(width: 66, height: 66)
                    .scaleEffect(isCapturing ? 0.82 : 1.0)
                    .animation(.spring(response: 0.2, dampingFraction: 0.55), value: isCapturing)
            }
        }
        .disabled(isCapturing)
    }
}
