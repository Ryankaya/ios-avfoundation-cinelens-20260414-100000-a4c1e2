import SwiftUI

// MARK: - GalleryView

struct GalleryView: View {
    @StateObject var viewModel: GalleryViewModel
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.adaptive(minimum: 110, maximum: 160), spacing: 2)]

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.media.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 2) {
                            ForEach(viewModel.media) { item in
                                thumbnailCell(for: item)
                            }
                        }
                    }
                }
            }
            .background(Color.black)
            .navigationTitle("Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("\(viewModel.media.count) photos")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $viewModel.selectedMedia) { item in
                if let img = item.image {
                    MediaDetailView(
                        image: img,
                        capturedAt: item.capturedAt,
                        onShare: { viewModel.share(item) }
                    )
                }
            }
            .sheet(isPresented: $viewModel.showShareSheet) {
                ShareSheet(items: viewModel.shareItems)
            }
        }
    }

    // MARK: - Thumbnail Cell

    private func thumbnailCell(for item: CapturedMedia) -> some View {
        Group {
            if let image = item.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .aspectRatio(1, contentMode: .fill)
                    .clipped()
            } else {
                Color.gray.opacity(0.3)
                    .aspectRatio(1, contentMode: .fill)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { viewModel.select(item) }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "camera.aperture")
                .font(.system(size: 72))
                .foregroundStyle(.white.opacity(0.25))
            Text("No Photos Yet")
                .font(.title2.bold())
                .foregroundStyle(.white.opacity(0.7))
            Text("Tap the shutter to capture your first photo.")
                .foregroundStyle(.secondary)
                .font(.subheadline)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - ShareSheet (UIActivityViewController wrapper)

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
