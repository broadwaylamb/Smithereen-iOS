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

struct UserProfilePictureView: View {
    var sizes: ImageSizes

    @EnvironmentObject private var palette: PaletteHolder

    @AppStorage(.roundProfilePictures) private var roundProfilePictures

    private var image: some View {
        GeometryReader { proxy in
            CacheableAsyncImage(
                size: proxy.size,
                sizes: sizes,
                content: { $0.resizable() },
                placeholder: { palette.loadingImagePlaceholder },
            )
        }
    }

    var body: some View {
        if roundProfilePictures {
            image.clipShape(Circle())
        } else {
            image.clipShape(RoundedRectangle(cornerRadius: Constants.pictureCornerRadius))
        }
    }
}

#Preview {
    UserProfilePictureView(sizes: ImageSizes())
        .environmentObject(PaletteHolder())
}
