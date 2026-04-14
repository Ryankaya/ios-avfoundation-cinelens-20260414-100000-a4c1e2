import SwiftUI
import AVFoundation

// MARK: - CameraView

struct CameraView: View {

    @StateObject private var viewModel = CameraViewModel()
    @State private var baseZoomFactor: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if viewModel.isAuthorized {
                livePreview
                controlsOverlay
            } else {
                UnauthorizedView()
            }
        }
        .statusBarHidden(true)
        .task { await viewModel.setup() }
        .onDisappear { viewModel.teardown() }
        .sheet(isPresented: $viewModel.showGallery) {
            GalleryView(viewModel: GalleryViewModel(media: viewModel.capturedMedia))
        }
        .alert(
            "Camera Error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Live Preview

    private var livePreview: some View {
        GeometryReader { geo in
            PreviewLayerView(session: viewModel.cameraService.session)
                .ignoresSafeArea()
                // Tap to focus
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            viewModel.tapToFocus(at: value.location, in: geo.size)
                        }
                )
                // Pinch to zoom
                .gesture(
                    MagnificationGesture()
                        .onChanged { scale in
                            viewModel.adjustZoom(by: scale, baseZoom: baseZoomFactor)
                        }
                        .onEnded { _ in
                            baseZoomFactor = viewModel.settings.zoomFactor
                        }
                )
                // Capture flash overlay
                .overlay {
                    if viewModel.captureFlashOverlay {
                        Color.white
                            .opacity(0.65)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                // Focus ring
                .overlay {
                    if viewModel.showFocusRing {
                        FocusRingView(
                            position: viewModel.focusRingPosition,
                            isVisible: viewModel.showFocusRing
                        )
                        .allowsHitTesting(false)
                    }
                }
                .animation(.easeInOut(duration: 0.15), value: viewModel.captureFlashOverlay)
        }
    }

    // MARK: - Controls Overlay

    private var controlsOverlay: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 18)
                .padding(.top, 10)

            Spacer()

            if viewModel.showExposurePanel {
                ExposurePanel(
                    bias: Binding(
                        get: { viewModel.settings.exposureBias },
                        set: { viewModel.setExposureBias($0) }
                    ),
                    onCommit: { viewModel.setExposureBias($0) }
                )
                .padding(.horizontal, 24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            bottomBar
                .padding(.horizontal, 28)
                .padding(.bottom, 44)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: viewModel.showExposurePanel)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            // Flash toggle
            Button { viewModel.cycleFlash() } label: {
                Image(systemName: viewModel.settings.flash.systemImage)
                    .font(.system(size: 20))
                    .foregroundStyle(viewModel.settings.flash == .off ? .white.opacity(0.5) : .yellow)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.black.opacity(0.35)))
            }

            Spacer()

            // App wordmark
            Text("CINE LENS")
                .font(.system(size: 13, weight: .black, design: .monospaced))
                .foregroundStyle(.white)
                .tracking(3)

            Spacer()

            // Exposure toggle
            Button {
                withAnimation { viewModel.showExposurePanel.toggle() }
            } label: {
                Image(systemName: viewModel.showExposurePanel ? "sun.max.fill" : "plusminus.circle")
                    .font(.system(size: 20))
                    .foregroundStyle(viewModel.showExposurePanel ? .yellow : .white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.black.opacity(0.35)))
            }
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack(alignment: .center) {
            // Gallery thumbnail
            galleryThumb

            Spacer()

            // Shutter
            ShutterButton(isCapturing: viewModel.isCapturing) {
                viewModel.capturePhoto()
            }

            Spacer()

            // Flip camera
            Button { viewModel.flipCamera() } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Color.black.opacity(0.35)))
            }
        }
        .overlay(alignment: .top) {
            // Zoom presets float above the bottom bar
            ZoomRail(currentZoom: viewModel.settings.zoomFactor) { factor in
                baseZoomFactor = factor
                viewModel.setZoomPreset(factor)
            }
            .offset(y: -54)
        }
    }

    // MARK: - Gallery Thumbnail

    private var galleryThumb: some View {
        Button { viewModel.showGallery = true } label: {
            Group {
                if let latest = viewModel.capturedMedia.first?.image {
                    Image(uiImage: latest)
                        .resizable()
                        .scaledToFill()
                } else {
                    Color.white.opacity(0.12)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundStyle(.white.opacity(0.5))
                        )
                }
            }
            .frame(width: 52, height: 52)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white, lineWidth: 1.5)
            )
        }
    }
}

// MARK: - UnauthorizedView

private struct UnauthorizedView: View {
    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "camera.slash.fill")
                .font(.system(size: 64))
                .foregroundStyle(.white.opacity(0.55))

            Text("Camera Access Required")
                .font(.title2.bold())
                .foregroundStyle(.white)

            Text("CineLens needs camera access to function.\nEnable it in Settings → Privacy → Camera.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.65))
                .padding(.horizontal, 40)

            Button("Open Settings") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
            .buttonStyle(.borderedProminent)
            .tint(.yellow)
        }
    }
}
