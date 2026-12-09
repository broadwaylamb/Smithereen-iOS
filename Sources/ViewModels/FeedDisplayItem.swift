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

enum FeedDisplayItem {
    struct Header {
        unowned var postViewModel: PostViewModel
        var postKind: PostKind
        var profilePictureViewModel: AsyncImageViewModel
    }

    struct TextBlock {
        var postKind: PostKind
        var block: RichText.FlattenedBlock
    }

    struct MediaGrid {
        var postKind: PostKind
        var viewModel: MediaGridViewModel
    }

    struct Footer {
        unowned var postViewModel: PostViewModel
    }

    case header(Header)
    case textBlock(TextBlock)
    case mediaGrid(MediaGrid)
    case footer(Footer)
}

