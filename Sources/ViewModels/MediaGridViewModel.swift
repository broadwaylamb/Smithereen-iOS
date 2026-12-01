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

import SwiftUI
import SmithereenAPI
import MediaGridLayout

@MainActor
final class MediaGridViewModel: ObservableObject {
    @MainActor
    enum GridItem: @MainActor HasAspectRatio {
        case graffiti(GraffitiViewModel)
        case photo(PhotoViewModel)
        case video(VideoThumbnailViewModel)

        var asyncImage: AsyncImageViewModel {
            switch self {
            case .graffiti(let vm):
                vm.asyncImageViewModel
            case .photo(let vm):
                vm.asyncImageViewModel
            case .video(let vm):
                vm.preview
            }
        }

        var aspectRatio: Double {
            switch self {
            case .graffiti(let vm):
                vm.aspectRatio
            case .photo(let vm):
                vm.aspectRatio
            case .video(let vm):
                vm.aspectRatio
            }
        }
    }

    @Published private(set) var layout: MediaLayoutResult<GridItem>

    private init(layout: MediaLayoutResult<GridItem>) {
        self.layout = layout
    }

    private nonisolated static let helper = MediaLayout()

    static func create(_ attachments: [Attachment]?) -> MediaGridViewModel? {
        guard let attachments else { return nil }
        var graffitis = [GraffitiViewModel]()
        var photos = [PhotoViewModel]()
        var videos = [VideoThumbnailViewModel]()
        for attachment in attachments {
            switch attachment {
            case .photo(let photo):
                photos.append(PhotoViewModel(photo: photo))
            case .graffiti(let graffiti):
                graffitis.append(GraffitiViewModel(graffiti: graffiti))
            case .video(let video):
                videos.append(VideoThumbnailViewModel(video: video))
            case .audio, .poll:
                continue
            }
        }

        if graffitis.isEmpty && photos.isEmpty && videos.isEmpty {
            return nil
        }

        let items = graffitis.map(GridItem.graffiti)
            + photos.map(GridItem.photo)
            + videos.map(GridItem.video)

        let layout = helper.generate(items)

        return MediaGridViewModel(layout: layout)
    }

    func computeTilePlacement(in rect: CGRect, gap: CGFloat) -> [CGRect] {
        layout.computeTilePlacement(
            bounds: Rectangle(
                x: rect.minX,
                y: rect.minY,
                width: rect.width,
                height: rect.height
            ),
            gap: gap,
        ).map(CGRect.init)
    }

    func loadPreviews(baseSize: CGSize, gap: CGFloat, displayScale: CGFloat) {
        let placement = computeTilePlacement(
            in: CGRect(origin: .zero, size: baseSize),
            gap: gap,
        )
        for (i, tile) in layout.tiles.enumerated() {
            let size = placement[i].size
            switch tile.element {
            case .graffiti(let vm):
                vm.asyncImageViewModel
                    .loadImage(fitting: size, displayScale: displayScale)
            case .photo(let vm):
                vm.asyncImageViewModel
                    .loadImage(fitting: size, displayScale: displayScale)
            case .video(let vm):
                vm.loadThumbnail(fitting: size, displayScale: displayScale)
            }
        }
    }

    func cancelLoadingPreviews() {
        for tile in layout.tiles {
            switch tile.element {
            case .graffiti(let vm):
                vm.asyncImageViewModel.cancelLoading()
            case .photo(let vm):
                vm.asyncImageViewModel.cancelLoading()
            case .video(let vm):
                vm.cancelLoadingThumbnail()
            }
        }
    }
}
