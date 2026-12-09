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

import SmithereenAPI
import UIKit

struct ImageSizes: Hashable {
    fileprivate struct Entry: Hashable {
        var size: CGSize
        var url: URL
    }
    fileprivate var sizes: [Entry] = []

    var isEmpty: Bool {
        sizes.isEmpty
    }

    var aspectRatio: CGFloat {
        sizes.last?.size.aspectRatio ?? 1
    }

    mutating func append(size: CGFloat, url: URL?) {
        append(size: CGSize(width: size, height: size), url: url)
    }

    mutating func append(size: CGSize, url: URL?) {
        if let url {
            sizes.append(Entry(size: size, url: url))
        }
    }

    func sizeThatFits(_ size: CGSize, scale: CGFloat) -> ImageLocation? {
        return sizeThatFits(width: size.width, height: size.height, scale: scale)
    }

    func sizeThatFits(width: CGFloat, height: CGFloat, scale: CGFloat) -> ImageLocation? {
        let proposedAspectRatio = width / height

        for entry in sizes {
            let size = entry.size
            let url = entry.url
            if proposedAspectRatio >= size.aspectRatio && size.width >= width * scale {
                return ImageLocation(url: url)
            }
            if proposedAspectRatio < size.aspectRatio && size.height >= height * scale {
                return ImageLocation(url: url)
            }
        }
        return sizes.last.map { ImageLocation(url: $0.url) }
    }
}

extension ImageSizes {
    init(size: CGSize, url: URL) {
        self.sizes.append(Entry(size: size, url: url))
    }
}

extension Photo {
    var imageSizes: ImageSizes {
        ImageSizes(
            sizes: sizes.map {
                .init(size: CGSize(width: $0.width, height: $0.height), url: $0.url)
            }.sorted { a, b in a.size.width < b.size.width }
        )
    }
}

extension Graffiti {
    var imageSizes: ImageSizes {
        var sizes = ImageSizes()
        sizes.append(size: 320, url: previewUrl)
        sizes.append(size: 2560, url: url)
        return sizes
    }
}
