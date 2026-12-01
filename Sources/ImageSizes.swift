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

struct ImageSizes {
    fileprivate var sizes: [(CGSize, URL)] = []

    var isEmpty: Bool {
        sizes.isEmpty
    }

    var aspectRatio: CGFloat {
        sizes.last?.0.aspectRatio ?? 1
    }

    mutating func append(size: CGFloat, url: URL?) {
        append(size: CGSize(width: size, height: size), url: url)
    }

    mutating func append(size: CGSize, url: URL?) {
        if let url {
            sizes.append((size, url))
        }
    }

    func sizeThatFits(_ size: CGSize, scale: CGFloat) -> ImageLocation? {
        return sizeThatFits(width: size.width, height: size.height, scale: scale)
    }

    func sizeThatFits(width: CGFloat, height: CGFloat, scale: CGFloat) -> ImageLocation? {
        let proposedAspectRatio = width / height

        for (size, url) in sizes {
            if proposedAspectRatio >= size.aspectRatio && size.width >= width * scale {
                return ImageLocation(url: url)
            }
            if proposedAspectRatio < size.aspectRatio && size.height >= height * scale {
                return ImageLocation(url: url)
            }
        }
        return sizes.last.map { (_ , url) in ImageLocation(url: url) }
    }
}

extension Photo {
    var imageSizes: ImageSizes {
        ImageSizes(
            sizes: sizes.map {
                (CGSize(width: $0.width, height: $0.height), $0.url)
            }.sorted { a, b in a.0.width < b.0.width }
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
