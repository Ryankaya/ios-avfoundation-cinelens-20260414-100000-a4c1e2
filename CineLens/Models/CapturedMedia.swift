import UIKit

// MARK: - MediaType

enum MediaType {
    case photo(UIImage)
}

// MARK: - CapturedMedia

struct CapturedMedia: Identifiable {
    let id: UUID
    let type: MediaType
    let capturedAt: Date

    var image: UIImage? {
        guard case .photo(let img) = type else { return nil }
        return img
    }

    init(id: UUID = UUID(), type: MediaType, capturedAt: Date = .now) {
        self.id = id
        self.type = type
        self.capturedAt = capturedAt
    }
}
