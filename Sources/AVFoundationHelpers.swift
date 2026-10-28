import AVFoundation
import UIKit

extension AVAssetImageGenerator {
    @MainActor
    func loadThumbnail(at time: CMTime) async throws -> UIImage {
        if #available(iOS 16, *) {
            let cgImage = try await image(at: time).image
            return UIImage(cgImage: cgImage)
        }
        let cgImage = try await withCheckedThrowingContinuation { continuation in
            self.generateCGImagesAsynchronously(
                forTimes: [NSValue(time: time)]) { _, image, _, result, error in
                    switch result {
                    case .succeeded:
                        continuation.resume(returning: image!)
                    case .failed:
                        continuation.resume(throwing: error!)
                    case .cancelled:
                        continuation.resume(throwing: CancellationError())
                    @unknown default:
                        continuation.resume(throwing: CancellationError())
                    }
                }
        }
        return UIImage(cgImage: cgImage)
    }
}

extension AVAssetImageGenerator: @unchecked @retroactive Sendable {}
