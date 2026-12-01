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
import SwiftUI
import SmithereenAPI
import MediaGridLayout

@MainActor
final class VideoThumbnailViewModel: ObservableObject, Identifiable, @MainActor HasAspectRatio {
    private(set) var video: Video
    let preview: AsyncImageViewModel

    private let asset: AVURLAsset

    private var durationLoaded = false
    private var durationLoadingTask: Task<Void, Never>?

    private static let unavailableDurationPlaceholder = "-:--"

    // TODO: Set proper duration when supported by API
    @Published private(set) var duration: String = unavailableDurationPlaceholder

    private var imageGenerator: AVAssetImageGenerator?
    private var thumbnailLoadingTask: Task<Void, Never>?

    init(video: Video) {
        self.video = video
        self.preview = AsyncImageViewModel(sizes: ImageSizes(), blurHash: video.blurhash)
        self.asset = AVURLAsset(url: video.url)
        self.imageGenerator = AVAssetImageGenerator(asset: asset)
        preview.setPendingState()
    }

    var aspectRatio: Double {
        if let width = video.width, let height = video.height {
            Double(width) / Double(height)
        } else {
            4.0 / 3.0
        }
    }

    func loadThumbnail(fitting: CGSize, displayScale: CGFloat) {
        if !durationLoaded {
            durationLoadingTask = Task {
                do {
                    let duration = try await asset.load(.duration)
                    self.duration = MediaDurationFormatter
                        .default
                        .string(from: duration.seconds)
                    ?? Self.unavailableDurationPlaceholder
                } catch {
                    self.duration = Self.unavailableDurationPlaceholder
                }
                durationLoaded = true
                durationLoadingTask = nil
            }
        }
        if case .pending = preview.phase {
            let imageGenerator = AVAssetImageGenerator(asset: asset)
            imageGenerator.maximumSize = CGSize(
                width: fitting.width * displayScale,
                height: 0
            )
            self.imageGenerator = imageGenerator
            thumbnailLoadingTask = Task {
                do {
                    let image = try await imageGenerator.loadThumbnail(at: .zero)
                    self.preview.setSuccessState(image)
                    self.video.width = Int(image.size.width * displayScale)
                    self.video.height = Int(image.size.height * displayScale)
                } catch {
                    self.preview.setErrorState(error)
                }
            }
        }
    }

    func cancelLoadingThumbnail() {
        durationLoadingTask?.cancel()
        imageGenerator?.cancelAllCGImageGeneration()
        thumbnailLoadingTask?.cancel()
    }
}
