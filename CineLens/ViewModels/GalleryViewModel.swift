import UIKit
import Combine

// MARK: - GalleryViewModel

@MainActor
final class GalleryViewModel: ObservableObject {

    // MARK: - Published State

    @Published var selectedMedia: CapturedMedia?
    @Published var shareItems: [Any] = []
    @Published var showShareSheet: Bool = false

    // MARK: - Input

    let media: [CapturedMedia]

    init(media: [CapturedMedia]) {
        self.media = media
    }

    // MARK: - Actions

    func select(_ item: CapturedMedia) {
        selectedMedia = item
    }

    func share(_ item: CapturedMedia) {
        var items: [Any] = []
        if let image = item.image { items.append(image) }
        guard !items.isEmpty else { return }
        shareItems = items
        showShareSheet = true
    }
}
