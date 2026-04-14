import AVFoundation
import UIKit

// MARK: - CameraError

enum CameraError: LocalizedError {
    case unauthorized
    case deviceUnavailable
    case captureFailed(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Camera access denied. Please enable it in Settings."
        case .deviceUnavailable:
            return "No camera device found."
        case .captureFailed(let reason):
            return "Capture failed: \(reason)"
        }
    }
}

// MARK: - CameraService

/// Manages the AVFoundation capture session. All session mutations run on `sessionQueue`.
/// The continuation-based `capturePhoto()` bridges async/await to the delegate callback.
final class CameraService: NSObject {

    // MARK: Public

    let session = AVCaptureSession()

    private(set) var currentPosition: AVCaptureDevice.Position = .back

    // MARK: Private

    private var currentInput: AVCaptureDeviceInput?
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.ryankaya.cinelens.session", qos: .userInitiated)

    /// Protected by sessionQueue access pattern.
    private var photoContinuation: CheckedContinuation<UIImage, Error>?

    // MARK: - Authorization

    func requestCameraAuthorization() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    // MARK: - Session Lifecycle

    func configure(position: AVCaptureDevice.Position = .back) {
        sessionQueue.async { [weak self] in
            self?.setupSession(position: position)
        }
    }

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, !session.isRunning else { return }
            session.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, session.isRunning else { return }
            session.stopRunning()
        }
    }

    // MARK: - Session Configuration (called on sessionQueue)

    private func setupSession(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .photo

        // Remove all existing I/O
        session.inputs.forEach { session.removeInput($0) }
        session.outputs.forEach { session.removeOutput($0) }

        // Video input
        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
            let input = try? AVCaptureDeviceInput(device: device)
        else { return }

        if session.canAddInput(input) {
            session.addInput(input)
            currentInput = input
            currentPosition = position
        }

        // Photo output
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.isHighResolutionCaptureEnabled = true
        }
    }

    // MARK: - Camera Controls

    func flipCamera() {
        configure(position: currentPosition == .back ? .front : .back)
    }

    func setZoom(_ factor: CGFloat) {
        sessionQueue.async { [weak self] in
            guard let device = self?.currentInput?.device else { return }
            let maxZoom = min(device.activeFormat.videoMaxZoomFactor, CameraSettings.zoomRange.upperBound)
            let clamped = max(CameraSettings.zoomRange.lowerBound, min(factor, maxZoom))
            try? device.lockForConfiguration()
            device.videoZoomFactor = clamped
            device.unlockForConfiguration()
        }
    }

    func setExposureBias(_ bias: Float) {
        sessionQueue.async { [weak self] in
            guard let device = self?.currentInput?.device else { return }
            let clamped = max(device.minExposureTargetBias, min(bias, device.maxExposureTargetBias))
            try? device.lockForConfiguration()
            device.setExposureTargetBias(clamped)
            device.unlockForConfiguration()
        }
    }

    func setFocusAndExposure(at normalizedPoint: CGPoint) {
        sessionQueue.async { [weak self] in
            guard let device = self?.currentInput?.device else { return }
            try? device.lockForConfiguration()
            if device.isFocusPointOfInterestSupported {
                device.focusPointOfInterest = normalizedPoint
                device.focusMode = .autoFocus
            }
            if device.isExposurePointOfInterestSupported {
                device.exposurePointOfInterest = normalizedPoint
                device.exposureMode = .autoExpose
            }
            device.unlockForConfiguration()
        }
    }

    func setTorch(on: Bool) {
        sessionQueue.async { [weak self] in
            guard let device = self?.currentInput?.device, device.hasTorch else { return }
            try? device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        }
    }

    // MARK: - Photo Capture

    /// Asynchronously captures a photo. Throws `CameraError` on failure.
    func capturePhoto(flashMode: AVCaptureDevice.FlashMode = .auto) async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async { [weak self] in
                guard let self else {
                    continuation.resume(throwing: CameraError.captureFailed("Service deallocated"))
                    return
                }
                self.photoContinuation = continuation
                let settings = AVCapturePhotoSettings()
                if self.photoOutput.supportedFlashModes.contains(flashMode) {
                    settings.flashMode = flashMode
                }
                self.photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraService: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        // Called on sessionQueue by AVFoundation.
        let continuation = photoContinuation
        photoContinuation = nil

        if let error {
            continuation?.resume(throwing: error)
            return
        }
        guard
            let data = photo.fileDataRepresentation(),
            let image = UIImage(data: data)
        else {
            continuation?.resume(throwing: CameraError.captureFailed("Invalid image data"))
            return
        }
        continuation?.resume(returning: image)
    }
}
