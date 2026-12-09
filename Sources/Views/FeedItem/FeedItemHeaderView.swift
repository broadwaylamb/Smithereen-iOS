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
import SmithereenAPI
import Combine
import SwiftUI

final class FeedItemHeaderView: UIView, @MainActor ContentView {

    struct Configuration: UIContentConfiguration {
        var viewModel: PostViewModel
        var profilePictureViewModel: AsyncImageViewModel
        var postKind: PostKind
        var nextItem: FeedDisplayItem?
        var palette: PaletteHolder
        var roundProfilePictures: Bool
        var environment: EnvironmentValues

        var repostID: WallPostID? {
            switch postKind {
            case .regular:
                nil
            case .repost(let repostInfo):
                repostInfo.repostedPostID
            }
        }

        var hasDetailsButton: Bool {
            postKind == .regular
        }

        @MainActor
        var author: PostAuthor {
            viewModel.getAuthor(repostID)
        }

        func makeContentView() -> any UIView & UIContentView {
            return FeedItemHeaderView(configuration: self)
        }

        func updated(for state: any UIConfigurationState) -> Configuration {
            self
        }
    }

    var configuration: Configuration {
        didSet {
            configurationDidChange()
            setNeedsLayout()
        }
    }

    private let profilePictureButton = {
        let button = UIButton()
        button.imageView?.contentMode = .scaleAspectFill
        return button
    }()

    private static func makeTextButton(_ block: (UILabel) -> Void) -> UILabel {
        let label = UILabel()
        label.adjustsFontForContentSizeCategory = true
        block(label)
        return label
    }

    private let authorNameLabel = makeTextButton { label in
        label.numberOfLines = 2
        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body)
        let font = UIFont.boldSystemFont(ofSize: descriptor.pointSize)
        let metrics = UIFontMetrics(forTextStyle: .body)
        label.font = metrics.scaledFont(for: font)
    }

    private let dateLabel = makeTextButton { label in
        label.font = .preferredFont(forTextStyle: .caption1)
    }

    private static let detailsImage = UIImage.ellipsis
    private static let mastodonRepostImage = UIImage.repostHeaderMastodonStyle
    private static let quoteRepostImage = UIImage.repostHeaderQuote

    private let detailsButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.image = detailsImage
        config.background.cornerRadius = 0
        let button = UIButton(configuration: config)
        button.showsMenuAsPrimaryAction = true
        return button
    }()

    private var paletteSubscription: AnyCancellable?
    private var profilePictureSubscription: AnyCancellable?
    private var roundProfilePicturesSubscription: AnyCancellable?

    init(configuration: Configuration) {
        self.configuration = configuration
        super.init(frame: .zero)
        isOpaque = false
        addSubview(profilePictureButton)
        addSubview(authorNameLabel)
        addSubview(dateLabel)
        paletteDidUpdate(configuration.palette.palette)
        configurationDidChange()
        profilePictureButton
            .addTarget(self, action: #selector(navigateToPostAuthor), for: .touchUpInside)
        roundProfilePicturesSubscription = UserDefaults
            .standard
            .publisher(for: .roundProfilePictures)
            .sink { [weak self] newValue in
                self?.configuration.roundProfilePictures = newValue
                self?.updateProfilePictureCornerRadius()
            }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var imageSize: CGSize {
        metrics.profilePictureSize(postKind: configuration.postKind)
    }

    private func addOrRemoveSubview(_ subview: UIView, if condition: Bool) {
        if condition {
            if subview.superview == nil {
                addSubview(subview)
            }
        } else {
            subview.removeFromSuperview()
        }
    }

    private func updateAuthorName(_ palette: Palette) {
        let authorName = configuration.author.displayedName

        switch configuration.postKind {
        case .regular:
            authorNameLabel.attributedText = nil
            authorNameLabel.text = authorName
        case .repost(let repostInfo):
            let image = repostInfo.isMastodonStyle
                ? Self.mastodonRepostImage
                : Self.quoteRepostImage
            let attachment = NSTextAttachment(
                image: image.withTintColor(palette.$repostIcon.uiColor)
            )
            let repostIconSize = UIFontMetrics(forTextStyle: .body)
                .scaledValue(for: 13, compatibleWith: traitCollection)
            attachment.bounds.size = CGSize(width: repostIconSize, height: repostIconSize)
            let title = NSMutableAttributedString(attachment: attachment)
            title.append(NSAttributedString(string: " " + authorName))
            authorNameLabel.text = nil
            authorNameLabel.attributedText = title
        }
    }

    private func updateProfilePictureCornerRadius() {
        let profilePicCornerRadius = configuration.roundProfilePictures
            ? imageSize.width / 2
            : Constants.pictureCornerRadius
        profilePictureButton.layer.cornerRadius = profilePicCornerRadius
        profilePictureButton.imageView?.layer.cornerRadius = profilePicCornerRadius
    }

    private func configurationDidChange() {
        updateAuthorName(configuration.palette.palette)
        let date = configuration.viewModel.getPostDate(postID: configuration.repostID)
        switch configuration.postKind {
        case .regular:
            dateLabel.text = date
        case .repost(let repostInfo):
            dateLabel.text = repostInfo.entity.grayText(date)
        }

        addOrRemoveSubview(detailsButton, if: configuration.hasDetailsButton)
        configureDetailsMenu()

        paletteSubscription = configuration.palette.$palette
            .sink { [weak self] palette in
                self?.paletteDidUpdate(palette)
            }

        let ppvm = configuration.profilePictureViewModel
        profilePictureSubscription = ppvm
            .$phase
            .sink { [weak self] phase in
                guard let self, self.configuration.profilePictureViewModel === ppvm else{
                    return
                }
                self.profilePictureButton.replaceImageWithAnimation(phase.image)
            }
        profilePictureButton.replaceImageWithAnimation(ppvm.currentImage)


        updateProfilePictureCornerRadius()
        traitCollectionDidChange(traitCollection)
    }

    private func configureDetailsMenu() {
        let vm = configuration.viewModel
        let postURLActions = [
            UIAction(title: String(localized: "Open in Browser")) { [unowned self] _ in
                self.configuration
                    .environment
                    .openURL(vm.originalPostURL)
            },
            UIAction(title: String(localized: "Copy Link to Post")) { _ in
                UIPasteboard.general.url = vm.originalPostURL
            },
        ]
        var ownPostActions = [UIAction]()
        if vm.post.canPin ?? false {
            ownPostActions.append(
                UIAction(title: String(localized: "Pin Post")) { _ in
                    // TODO: Pin post
                }
            )
        }
        if vm.post.canEdit {
            ownPostActions.append(
                UIAction(title: String(localized: "Edit Post")) { _ in
                    // TODO: Edit post
                }
            )
        }
        if vm.post.canDelete {
            ownPostActions.append(
                UIAction(
                    title: String(localized: "Delete Post"),
                    attributes: .destructive,
                ) { _ in
                    // TODO: Delete post
                }
            )
        }

        var othersPostActions = [UIAction]()
        if !vm.isOwnPost {
            othersPostActions.append(
                UIAction(title: String(localized: "Report")) { _ in
                    // TODO: Report
                }
            )
            othersPostActions.append(
                UIAction(title: String(localized: "Hide News")) { _ in
                    // TODO: Hide News
                }
            )
        }

        detailsButton.menu = UIMenu(
            title: "",
            children: [
                postURLActions,
                ownPostActions,
                othersPostActions,
            ].map {
                UIMenu(title: "", options: .displayInline, children: $0)
            }
        )
    }

    private func paletteDidUpdate(_ palette: Palette) {
        updateAuthorName(palette)
        profilePictureButton.backgroundColor = palette.$loadingImagePlaceholder.uiColor
        authorNameLabel.tintColor = palette.$accent.uiColor
        authorNameLabel.textColor = authorNameLabel.tintColor
        dateLabel.tintColor = palette.$grayText.uiColor
        dateLabel.textColor = dateLabel.tintColor
        setNeedsDisplay()
    }

    private var topInset: CGFloat {
        switch configuration.postKind {
        case .regular:
            traitCollection.horizontalSizeClass == .regular ? 13 : 7
        case .repost:
            traitCollection.horizontalSizeClass == .regular ? 10 : 6
        }
    }

    private var metrics: FeedViewMetrics {
        FeedViewMetrics(traitCollection: traitCollection)
    }

    private var authorNameX: CGFloat {
        metrics.horizontalInset
            + metrics.totalRepostOffset(postKind: configuration.postKind)
            + imageSize.width
            + 8
    }

    private func availableTitleSize(cellWidth: CGFloat) -> CGSize {
        let metrics = self.metrics
        let detailButtonWidthWithPadding = configuration.hasDetailsButton
            ? metrics.detailButtonSize.width + 8
            : 0
        return CGSize(
            width: cellWidth
                - authorNameX
                - detailButtonWidthWithPadding
                - metrics.horizontalInset,
            height: .greatestFiniteMagnitude,
        )
    }

    private var grayTextTopSpacing: CGFloat { 1 }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        setNeedsDisplay()
        setNeedsLayout()
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)
        drawRepostVerticalLines(
            postKind: configuration.postKind,
            topInset: topInset,
            bottomInset: metrics.bottomOffset(before: configuration.nextItem),
            palette: configuration.palette.palette,
            traitCollection: traitCollection
        )
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let metrics = self.metrics
        let horizontalInset = metrics.horizontalInset
        let profilePictureSize = self.imageSize
        profilePictureButton.frame = CGRect(
            x: horizontalInset
                + metrics.totalRepostOffset(postKind: configuration.postKind),
            y: topInset,
            width: profilePictureSize.width,
            height: profilePictureSize.height,
        )

        let availableTitleSize = availableTitleSize(cellWidth: bounds.width)
        authorNameLabel.frame.size = authorNameLabel.sizeThatFits(availableTitleSize)
        dateLabel.frame.size = dateLabel.sizeThatFits(availableTitleSize)

        let authorNameAndGrayTextStackHeight = authorNameLabel.frame.size.height
            + grayTextTopSpacing
            + dateLabel.frame.size.height

        // Center the stack relative to the profile picture if it's height is less than
        // the height of the profile picture, otherwise align their top borders.
        authorNameLabel.frame.origin = CGPoint(
            x: authorNameX,
            y: topInset
                + max(0, (profilePictureSize.height - authorNameAndGrayTextStackHeight) / 2),
        )

        dateLabel.frame.origin = CGPoint(
            x: authorNameX,
            y: authorNameLabel.frame.maxY + grayTextTopSpacing
        )

        if configuration.hasDetailsButton {
            let detailButtonSize = metrics.detailButtonSize
            detailsButton.frame = CGRect(
                origin: CGPoint(
                    x: bounds.width - horizontalInset - detailButtonSize.width,
                    y: topInset,
                ),
                size: detailButtonSize
            )
        }
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let availableTitleSize = availableTitleSize(cellWidth: size.width)
        let height = topInset + max(
            imageSize.height,
            authorNameLabel.sizeThatFits(availableTitleSize).height
                + grayTextTopSpacing
                + dateLabel.sizeThatFits(availableTitleSize).height,
        ) + metrics.bottomOffset(before: configuration.nextItem)

        return CGSize(width: size.width, height: height)
    }

    @objc
    private func navigateToPostAuthor() {
        let author = configuration.author
        if let userID = author.id?.userID {
            configuration
                .environment
                .pushToNavigationStack(UserProfileNavigationItem(userID: userID))
        } else if let _ = author.id?.groupID {
            // TODO: Navigate to group
        } else {
            configuration
                .environment
                .pushToNavigationStack(UserProfileNavigationItem(userID: nil))
        }
    }
}

extension UIView {
    func drawRepostVerticalLines(
        postKind: PostKind,
        topInset: CGFloat,
        bottomInset: CGFloat,
        palette: Palette,
        traitCollection: UITraitCollection
    ) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        let metrics = FeedViewMetrics(traitCollection: traitCollection)
        let lineThickness = metrics.verticalLineThickness

        if traitCollection.horizontalSizeClass == .regular,
           case .repost(let repostInfo) = postKind {

            let horizontalInset = metrics.horizontalInset
            let singleRepostOffset = metrics.singleRepostOffset

            context.setStrokeColor(palette.$repostVerticalLine.cgColor)
            context.setLineWidth(lineThickness)

            for level in 0...repostInfo.level {
                context.beginPath()
                let offset =
                    horizontalInset + lineThickness / 2 + singleRepostOffset * CGFloat(level)
                let y = level == repostInfo.level ? topInset : 0
                context.addLines(
                    between: [
                        CGPoint(x: offset, y: y),
                        CGPoint(x: offset, y: bounds.height - bottomInset)
                    ]
                )
                context.strokePath()
            }
        }
    }
}
