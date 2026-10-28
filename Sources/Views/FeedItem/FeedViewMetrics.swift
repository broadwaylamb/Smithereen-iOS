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
