import SwiftUI

// MARK: - ZoomRail

/// Compact horizontal zoom preset selector (1x / 2x / 3x).
struct ZoomRail: View {
    let currentZoom: CGFloat
    let onSelect: (CGFloat) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(CameraSettings.zoomPresets, id: \.self) { factor in
                let isActive = abs(currentZoom - factor) < 0.15
                Button {
                    onSelect(factor)
                } label: {
                    Text(factor == 1.0 ? "1×" : "\(Int(factor))×")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(isActive ? Color.black : Color.white)
                        .frame(width: 38, height: 38)
                        .background(
                            Circle()
                                .fill(isActive ? Color.yellow : Color.white.opacity(0.18))
                        )
                        .scaleEffect(isActive ? 1.1 : 1.0)
                        .animation(.spring(response: 0.25), value: isActive)
                }
            }
        }
    }
}
