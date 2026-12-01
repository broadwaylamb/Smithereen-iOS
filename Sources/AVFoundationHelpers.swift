// Smithereen for iOS
// Copyright © 2026 Sergej Jaskiewicz
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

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
