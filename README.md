# CineLens — AVFoundation Camera App

A production-quality iOS camera app built with **AVFoundation** and SwiftUI, following strict MVVM architecture.

## Feature: AVFoundation

CineLens demonstrates the full power of Apple's **AVFoundation** framework for real-time camera capture:

- **AVCaptureSession** — configures and manages the full camera pipeline (inputs → session → outputs)
- **AVCaptureVideoPreviewLayer** — renders a live, GPU-accelerated preview via a `UIViewRepresentable`
- **AVCapturePhotoOutput** — high-resolution still photo capture with flash mode support
- **AVCaptureDevice** — programmatic control of zoom factor, exposure bias, focus point, torch
- **Tap-to-focus / tap-to-expose** — maps screen tap coordinates to normalized camera sensor space
- **Pinch-to-zoom** — gesture-driven `videoZoomFactor` with clamped range
- **Manual exposure control** — `setExposureTargetBias(_:)` via an EV slider (-2.0 → +2.0)
- **Front/back camera switching** — reconfigures the session with a new `AVCaptureDeviceInput`
- **Photo Library saving** — async `PHPhotoLibrary.performChanges` with `PHAssetChangeRequest`

## Architecture (MVVM)

```
Models/
  CapturedMedia.swift      — value type representing a captured photo
  CameraSettings.swift     — settings struct (flash, zoom, exposure, position)

Services/
  CameraService.swift      — AVFoundation layer; session queue, async/await capture

ViewModels/
  CameraViewModel.swift    — @MainActor ObservableObject, drives all UI state
  GalleryViewModel.swift   — gallery selection and share sheet state

Views/
  CameraView.swift         — main camera screen with preview and controls
  PreviewLayerView.swift   — UIViewRepresentable wrapping AVCaptureVideoPreviewLayer
  FocusRingView.swift      — animated tap-to-focus indicator
  ShutterButton.swift      — spring-animated capture button
  ZoomRail.swift           — 1x/2x/3x preset selector
  ExposurePanel.swift      — EV slider panel
  GalleryView.swift        — captured photo grid
  MediaDetailView.swift    — pinch/zoom photo detail + share
```

## Apple Documentation

- [AVFoundation — Camera Capture](https://developer.apple.com/documentation/avfoundation/cameras_and_media_capture)
- [AVCaptureSession](https://developer.apple.com/documentation/avfoundation/avcapturesession)
- [AVCapturePhotoOutput](https://developer.apple.com/documentation/avfoundation/avcapturephotooutput)
- [AVCaptureDevice](https://developer.apple.com/documentation/avfoundation/avcapturedevice)
- [AVCaptureVideoPreviewLayer](https://developer.apple.com/documentation/avfoundation/avcapturevideopreviewlayer)

## Requirements

- iOS 16.2+
- Xcode 15+
- Physical iPhone (camera not available on Simulator)

## Build

```bash
xcodegen generate
open CineLens.xcodeproj
```
