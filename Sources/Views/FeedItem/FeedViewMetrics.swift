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

import UIKit
import MediaGridLayout

struct FeedViewMetrics {
    var traitCollection: UITraitCollection

    var horizontalInset: CGFloat {
        traitCollection.horizontalSizeClass == .regular ? 13 : 8
    }

    var singleRepostOffset: CGFloat {
        traitCollection.horizontalSizeClass == .regular ? 13 : 0
    }

    var footerSeparatorInsets: NSDirectionalEdgeInsets {
        NSDirectionalEdgeInsets(
            top: 0,
            leading: horizontalInset + 3,
            bottom: 0,
            trailing: 0,
        )
    }

    func bottomOffset(before nextItem: FeedDisplayItem?) -> CGFloat {
        let isWide = traitCollection.horizontalSizeClass == .regular
        return switch nextItem {
        case .footer where isWide:
            15
        case nil where isWide:
            14
        case nil:
            11
        default:
            0
        }
    }

    func totalRepostOffset(postKind: PostKind) -> CGFloat {
        let level = switch postKind {
        case .regular:
            0
        case .repost(let repostInfo):
            repostInfo.level + 1
        }
        return CGFloat(level) * singleRepostOffset
    }

    func textLeadingOffset(
        postKind: PostKind,
        quoteLevel: Int,
    ) -> CGFloat {
        horizontalInset
            + totalRepostOffset(postKind: postKind)
            + CGFloat(quoteLevel) * (verticalLineThickness + quoteOffsetFromVerticalLine)
    }

    func availableTextWidth(
        baseWidth: CGFloat,
        postKind: PostKind,
        quoteLevel: Int,
    ) -> CGFloat {
        baseWidth
            - textLeadingOffset(postKind: postKind, quoteLevel: quoteLevel)
            - horizontalInset
    }

    var detailButtonSize: CGSize {
        CGSize(width: 32, height: 32)
    }

    func profilePictureSize(postKind: PostKind) -> CGSize {
        let isWide = traitCollection.horizontalSizeClass == .regular
        let baseSize: CGFloat =
            switch postKind {
            case .regular:
                isWide ? 55 : 42
            case .repost:
                isWide ? 50 : 34
            }
        let value = UIFontMetrics(forTextStyle: .body)
            .scaledValue(for: baseSize, compatibleWith: traitCollection)
        return CGSize(width: value, height: value)
    }

    var verticalLineThickness: CGFloat { 2 }

    var quoteOffsetFromVerticalLine: CGFloat { 8 }

    var paragraphSpacing: CGFloat {
        let fontMetrics = UIFontMetrics(forTextStyle: .body)
        return fontMetrics.scaledValue(for: 8, compatibleWith: traitCollection)
    }

    var maxMediaGridHeight: CGFloat {
        510
    }

    var mediaGridGap: CGFloat {
        traitCollection.horizontalSizeClass == .regular ? 6 : 2
    }

    func mediaGridRect<T: HasAspectRatio>(
        postKind: PostKind,
        proposedCellSize: CGSize,
        layout: MediaLayoutResult<T>,
    ) -> CGRect {
        let horizontalInset = traitCollection.horizontalSizeClass == .regular
            ? self.horizontalInset
            : 4
        let leadingOffset = horizontalInset + totalRepostOffset(postKind: postKind)
        let availableWidth = proposedCellSize.width - leadingOffset - horizontalInset
        let actualAspectRatio = CGFloat(layout.width) / CGFloat(layout.height)
        let actualSize = CGSize(
            width: availableWidth,
            height: min(availableWidth / actualAspectRatio, maxMediaGridHeight)
        )
        return CGRect(
            x: leadingOffset,
            y: 0,
            width: actualSize.width,
            height: actualSize.height,
        )
    }
}
