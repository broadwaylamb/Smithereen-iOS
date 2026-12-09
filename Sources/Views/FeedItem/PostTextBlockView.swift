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

import Combine
import UIKit
import SwiftUI
import SmithereenAPI

private let defaultBodyFont = UIFont
    .preferredFont(
        forTextStyle: .body,
        compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)
    )

final class PostTextBlockView: UIView, @MainActor ContentView {
    struct Configuration: UIContentConfiguration {
        var palette: PaletteHolder
        var postKind: PostKind
        var block: RichText.FlattenedBlock
        var previousItem: FeedDisplayItem
        var nextItem: FeedDisplayItem?
        var text: AttributedString
        var environment: EnvironmentValues

        // https://en.wikipedia.org/wiki/Subscript_and_superscript#HTML
        fileprivate static let subscriptFontSizeMultiplier: CGFloat = 0.75

        init(
            postKind: PostKind,
            block: RichText.FlattenedBlock,
            previousItem: FeedDisplayItem,
            nextItem: FeedDisplayItem?,
            palette: PaletteHolder,
            traitCollection: UITraitCollection,
            environment: EnvironmentValues
        ) {
            self.postKind = postKind
            self.block = block
            self.previousItem = previousItem
            self.nextItem = nextItem
            self.palette = palette
            self.environment = environment

            // TODO: Move this work off the main thread, cache rendered text?
            let fontMetrics = UIFontMetrics(forTextStyle: .body)
            let defaultCapHeight = defaultBodyFont.capHeight
            let baseFontSize = fontMetrics.scaledValue(
                for: defaultBodyFont.pointSize,
                compatibleWith: traitCollection
            )
            self.text = AttributedString(
                block.content,
                baseFontSize: baseFontSize,
                subscriptBaselineOffset: fontMetrics.scaledValue(
                    for: -defaultCapHeight * Self.subscriptFontSizeMultiplier / 2,
                    compatibleWith: traitCollection
                ),
                superscriptBaselineOffset: fontMetrics.scaledValue(
                    for: defaultCapHeight * (1 - Self.subscriptFontSizeMultiplier / 2),
                    compatibleWith: traitCollection,
                )
            )
            let font: UIFont = block.isCodeBlock
                ? .monospacedSystemFont(ofSize: baseFontSize, weight: .regular)
                : .systemFont(ofSize: baseFontSize)
            text.mergeAttributes(AttributeContainer().font(font))
        }

        func makeContentView() -> any UIView & UIContentView {
            PostTextBlockView(configuration: self)
        }
        
        func updated(for state: any UIConfigurationState) -> Configuration {
            Configuration(
                postKind: postKind,
                block: block,
                previousItem: previousItem,
                nextItem: nextItem,
                palette: palette,
                traitCollection: state.traitCollection,
                environment: environment,
            )
        }
    }

    var configuration: Configuration {
        didSet {
            configurationDidChange()
        }
    }

    private let codeBlockScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.layer.cornerRadius = 2
        return scrollView
    }()

    private let textView: UITextView = {
        let textView = UITextView()
        textView.isScrollEnabled = false
        textView.isEditable = false
        textView.isSelectable = false
        textView.backgroundColor = .clear
        return textView
    }()

    private let linkTapGestureRecognizer = UITapGestureRecognizer()

    private var paletteSubscription: AnyCancellable?

    init(configuration: Configuration) {
        self.configuration = configuration
        super.init(frame: .zero)
        linkTapGestureRecognizer.addTarget(self, action: #selector(linkTapped))
        textView.addGestureRecognizer(linkTapGestureRecognizer)
        isOpaque = false
        configurationDidChange()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var textContainerInset: UIEdgeInsets {
        if configuration.block.isCodeBlock {
            let value = UIFontMetrics(forTextStyle: .body)
                .scaledValue(for: 8, compatibleWith: traitCollection)
            return UIEdgeInsets(top: value, left: value, bottom: value, right: value)
        } else {
            return .zero
        }
    }

    private func configurationDidChange() {
        paletteSubscription = configuration.palette.$palette
            .sink { [weak self] palette in
                self?.paletteDidUpdate(palette)
            }
        let isCodeBlock = configuration.block.isCodeBlock
        textView.attributedText =
            try! NSAttributedString(configuration.text, including: \.smithereen)
        textView.textContainer.lineFragmentPadding = 0
        if isCodeBlock {
            codeBlockScrollView.addSubview(textView)
            addSubview(codeBlockScrollView)
            codeBlockScrollView.backgroundColor =
                configuration.palette.$postCodeBlockBackground.uiColor
            let inset = UIFontMetrics(forTextStyle: .body)
                .scaledValue(for: 8, compatibleWith: traitCollection)
            textView.textContainerInset =
                UIEdgeInsets(top: inset, left: inset, bottom: inset, right: inset)
        } else {
            codeBlockScrollView.removeFromSuperview()
            addSubview(textView)
            textView.textContainerInset = .zero
        }
        textView.textContainerInset = textContainerInset
        paletteDidUpdate(configuration.palette.palette)
        traitCollectionDidChange(traitCollection)
    }

    private func paletteDidUpdate(_ palette: Palette) {
        textView.tintColor = palette.$accent.uiColor
        setNeedsDisplay()
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        setNeedsDisplay()
    }

    @objc
    private func linkTapped(_ sender: UITapGestureRecognizer) {
        let tapLocation = sender.location(in: textView)
        guard let textPosition = textView.closestPosition(to: tapLocation) else {
            return
        }
        switch sender.state {
        case .ended:
            let attributes = textView.textStyling(at: textPosition, in: .forward)
            let env = configuration.environment
            if let userID = attributes?[.smithereenUserMention] as? UserID {
                env.pushToNavigationStack(UserProfileNavigationItem(userID: userID))
            } else if let url = attributes?[.link] as? URL {
                env.openURL(url)
            }
        default:
            break
        }
    }

    private var metrics: FeedViewMetrics {
        FeedViewMetrics(traitCollection: traitCollection)
    }

    private func contentViewSize(proposedWidth: CGFloat) -> CGSize {
        let metrics = self.metrics
        let availableWidth = metrics.availableTextWidth(
            baseWidth: proposedWidth,
            postKind: configuration.postKind,
            quoteLevel: configuration.block.quoteLevel,
        )
        let textHeight = if configuration.block.isCodeBlock {
            textView
                .sizeThatFits(width: .greatestFiniteMagnitude)
                .height
        } else {
            textView.sizeThatFits(width: availableWidth).height
        }
        return CGSize(width: availableWidth, height: textHeight)
    }

    private var textViewLeadingOffset: CGFloat {
        metrics.textLeadingOffset(
            postKind: configuration.postKind,
            quoteLevel: configuration.block.quoteLevel,
        )
    }

    private var topOffset: CGFloat {
        if case .header = configuration.previousItem {
            traitCollection.horizontalSizeClass == .regular ? 12 : 10
        } else {
            metrics.paragraphSpacing
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let contentFrame = CGRect(
            origin: CGPoint(x: textViewLeadingOffset, y: topOffset),
            size: contentViewSize(proposedWidth: bounds.width),
        )
        if configuration.block.isCodeBlock {
            codeBlockScrollView.frame = contentFrame
            textView.frame.origin = .zero
            textView.frame.size = textView.sizeThatFits(width: .greatestFiniteMagnitude)
            codeBlockScrollView.contentSize = textView.frame.size
        } else {
            textView.frame = contentFrame
        }
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        CGSize(
            width: size.width,
            height: topOffset
                + contentViewSize(proposedWidth: size.width).height
                + metrics.bottomOffset(before: configuration.nextItem),
        )
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)
        let bottomOffset = metrics.bottomOffset(before: configuration.nextItem)
        drawRepostVerticalLines(
            postKind: configuration.postKind,
            topInset: 0,
            bottomInset: bottomOffset,
            palette: configuration.palette.palette,
            traitCollection: traitCollection,
        )

        let quoteLevel = configuration.block.quoteLevel
        if quoteLevel > 0, let context = UIGraphicsGetCurrentContext() {
            let metrics = self.metrics
            let lineThickness = metrics.verticalLineThickness
            context.setStrokeColor(configuration.palette.$accent.withAlpha(0.5).cgColor)
            context.setLineWidth(lineThickness)
            let start = metrics.textLeadingOffset(
                postKind: configuration.postKind,
                quoteLevel: 0,
            )
            let singleQuoteOffset = metrics.quoteOffsetFromVerticalLine
            for level in 0..<quoteLevel {
                context.beginPath()
                let offset = start
                    + lineThickness / 2
                    + CGFloat(level) * (lineThickness + singleQuoteOffset)
                let y: CGFloat = switch configuration.previousItem {
                case .header:
                    13
                case .textBlock(let item) where item.block.quoteLevel >= level + 1:
                    0
                default:
                    metrics.paragraphSpacing
                }
                context.addLines(
                    between: [
                        CGPoint(x: offset, y: y),
                        CGPoint(x: offset, y: bounds.height - bottomOffset)
                    ]
                )
                context.strokePath()
            }
        }
    }
}
