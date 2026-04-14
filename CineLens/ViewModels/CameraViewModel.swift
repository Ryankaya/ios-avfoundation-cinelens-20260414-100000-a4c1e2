import AVFoundation
import UIKit
import Photos
import Combine

// MARK: - CameraViewModel

@MainActor
final class CameraViewModel: ObservableObject {

    // MARK: - Published State

    @Published private(set) var capturedMedia: [CapturedMedia] = []
    @Published private(set) var isCapturing: Bool = false
    @Published private(set) var isAuthorized: Bool = false
    @Published private(set) var captureFlashOverlay: Bool = false
    @Published private(set) var showFocusRing: Bool = false
    @Published private(set) var focusRingPosition: CGPoint = .zero
    @Published var settings: CameraSettings = CameraSettings()
    @Published var showGallery: Bool = false
    @Published var errorMessage: String?
    @Published var showExposurePanel: Bool = false

    // MARK: - Services

    let cameraService: CameraService

    // MARK: - Init

    init(cameraService: CameraService = CameraService()) {
        self.cameraService = cameraService
    }

    // MARK: - Lifecycle

    func setup() async {
        isAuthorized = await cameraService.requestCameraAuthorization()
        guard isAuthorized else {
            errorMessage = CameraError.unauthorized.errorDescription
            return
        }
        cameraService.configure(position: settings.position)
        cameraService.start()
    }

    func teardown() {
        cameraService.stop()
    }

    // MARK: - Capture

    func capturePhoto() {
        guard !isCapturing else { return }
        isCapturing = true

        Task {
            defer { isCapturing = false }

            // Flash UI feedback
            captureFlashOverlay = true
            try? await Task.sleep(nanoseconds: 120_000_000) // 0.12 s
            captureFlashOverlay = false

            do {
                let image = try await cameraService.capturePhoto(flashMode: settings.flash.avMode)
                let media = CapturedMedia(type: .photo(image))
                capturedMedia.insert(media, at: 0)
                await saveToPhotoLibrary(image)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Camera Controls

    func flipCamera() {
        let newPosition: AVCaptureDevice.Position = settings.position == .back ? .front : .back
        settings.position = newPosition
        settings.zoomFactor = 1.0
        cameraService.flipCamera()
    }

    func cycleFlash() {
        let all = FlashSetting.allCases
        let idx = (all.firstIndex(of: settings.flash) ?? 0 + 1) % all.count
        settings.flash = all[idx]
    }

    func setZoomPreset(_ factor: CGFloat) {
        settings.zoomFactor = factor
        cameraService.setZoom(factor)
    }

    func adjustZoom(by multiplier: CGFloat, baseZoom: CGFloat) {
        let newZoom = (baseZoom * multiplier).clamped(to: CameraSettings.zoomRange)
        settings.zoomFactor = newZoom
        cameraService.setZoom(newZoom)
    }

    func setExposureBias(_ bias: Float) {
        settings.exposureBias = bias
        cameraService.setExposureBias(bias)
    }

    func toggleTorch() {
        settings.isTorchOn.toggle()
        cameraService.setTorch(on: settings.isTorchOn)
    }

    func tapToFocus(at screenPoint: CGPoint, in viewSize: CGSize) {
        // Convert screen point → normalized camera coordinates.
        // AVCaptureDevice uses (0,0) = top-left with x right, y down for portrait.
        let normalized = CGPoint(
            x: screenPoint.x / viewSize.width,
            y: screenPoint.y / viewSize.height
        )
        cameraService.setFocusAndExposure(at: normalized)

        // Focus ring animation
        focusRingPosition = screenPoint
        showFocusRing = true
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            showFocusRing = false
        }
    }

    // MARK: - Photo Library

    private func saveToPhotoLibrary(_ image: UIImage) async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { return }
        try? await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }
}

// MARK: - Comparable clamping helper

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
