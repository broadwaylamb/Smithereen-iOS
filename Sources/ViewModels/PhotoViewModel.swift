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
final class PhotoViewModel: ObservableObject, Identifiable, @MainActor HasAspectRatio {
    var photo: Photo
    let asyncImageViewModel: AsyncImageViewModel

    init(photo: Photo) {
        self.photo = photo
        self.asyncImageViewModel = AsyncImageViewModel(
            sizes: photo.imageSizes,
            blurHash: photo.blurhash,
        )
    }

    var aspectRatio: Double {
        photo.imageSizes.aspectRatio
    }
}
