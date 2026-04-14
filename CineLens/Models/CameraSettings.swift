import AVFoundation
import CoreGraphics

// MARK: - FlashMode wrapper (UI friendly)

enum FlashSetting: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case on   = "On"
    case off  = "Off"

    var id: String { rawValue }

    var avMode: AVCaptureDevice.FlashMode {
        switch self {
        case .auto: return .auto
        case .on:   return .on
        case .off:  return .off
        }
    }

    var systemImage: String {
        switch self {
        case .auto: return "bolt.badge.a.fill"
        case .on:   return "bolt.fill"
        case .off:  return "bolt.slash.fill"
        }
    }
}

// MARK: - CameraSettings

struct CameraSettings: Equatable {
    var position: AVCaptureDevice.Position = .back
    var flash: FlashSetting = .auto
    var exposureBias: Float = 0.0
    var zoomFactor: CGFloat = 1.0
    var isTorchOn: Bool = false

    static let exposureRange: ClosedRange<Float> = -2.0...2.0
    static let zoomRange: ClosedRange<CGFloat> = 1.0...5.0
    static let zoomPresets: [CGFloat] = [1.0, 2.0, 3.0]
}
