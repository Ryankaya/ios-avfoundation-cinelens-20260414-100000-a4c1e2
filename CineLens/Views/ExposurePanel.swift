import SwiftUI

// MARK: - ExposurePanel

/// Floating panel for manual exposure bias adjustment.
struct ExposurePanel: View {
    @Binding var bias: Float
    let onCommit: (Float) -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "sun.min.fill")
                    .foregroundStyle(.white.opacity(0.7))

                Slider(
                    value: Binding(
                        get: { Double(bias) },
                        set: { newVal in
                            bias = Float(newVal)
                            onCommit(Float(newVal))
                        }
                    ),
                    in: Double(CameraSettings.exposureRange.lowerBound)...Double(CameraSettings.exposureRange.upperBound)
                )
                .accentColor(.yellow)

                Image(systemName: "sun.max.fill")
                    .foregroundStyle(.white.opacity(0.7))
            }

            Text(String(format: "EV %+.1f", bias))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}
