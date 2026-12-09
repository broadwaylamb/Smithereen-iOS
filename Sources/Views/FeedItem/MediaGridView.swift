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
import Combine

final class MediaGridView: UIView, @MainActor ContentView {
    struct Configuration: UIContentConfiguration {
        var postKind: PostKind
        var viewModel: MediaGridViewModel
        var nextItem: FeedDisplayItem?
        var palette: PaletteHolder

        func makeContentView() -> any UIView & UIContentView {
            MediaGridView(configuration: self)
        }
        
        func updated(for state: any UIConfigurationState) -> Configuration {
            self
        }
    }

    var configuration: Configuration {
        didSet {
            configurationDidChange()
        }
    }

    private let buttons: [UIButton]

    private let videoDurationLabels: [UILabel]

    private var disposeBag = [AnyCancellable]()

    init(configuration: Configuration) {
        self.configuration = configuration
        self.buttons = (0..<10).map { _ in
            let button = UIButton()
            button.contentVerticalAlignment = .fill
            button.contentHorizontalAlignment = .fill
            return button
        }
        self.videoDurationLabels = (0..<10).map { _ in
            let label = UILabel()
            label.backgroundColor = .black.withAlphaComponent(0.5)
            label.textColor = .white
            label.textAlignment = .center
            label.clipsToBounds = true
            return label
        }
        super.init(frame: .zero)
        isOpaque = false
        configurationDidChange()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configurationDidChange() {
        for button in buttons {
            button.removeFromSuperview()
        }
        for label in videoDurationLabels {
            label.removeFromSuperview()
        }
        disposeBag.removeAll(keepingCapacity: true)

        let viewModel = configuration.viewModel
        let tiles = viewModel.layout.tiles
        assert(tiles.count <= buttons.count, "Too many tiles!")
        for (i, tile) in tiles.enumerated().prefix(buttons.count) {
            let button = buttons[i]
            let item = tile.element
            addSubview(button)
            let asyncImage = item.asyncImage
            asyncImage.$phase.sink { [weak self] phase in
                guard let self, self.configuration.viewModel === viewModel else{
                    return
                }
                button.replaceImageWithAnimation(phase.image)
            }
            .store(in: &disposeBag)
            button.replaceImageWithAnimation(item.asyncImage.currentImage)

            if case .video(let vm) = item {
                let label = videoDurationLabels[i]
                addSubview(label)
                vm.$duration.sink { [weak self] duration in
                    guard let self, self.configuration.viewModel === viewModel else{
                        return
                    }
                    label.text = duration
                    self.setNeedsLayout()
                }
                .store(in: &disposeBag)
                label.text = vm.duration

                button.imageView?.contentMode = .scaleAspectFit
            } else {
                button.imageView?.contentMode = .scaleAspectFill
            }
        }

        configuration.palette.$palette
            .sink { [weak self] palette in
                self?.paletteDidUpdate(palette)
            }
            .store(in: &disposeBag)

        paletteDidUpdate(configuration.palette.palette)
        traitCollectionDidChange(traitCollection)
        setNeedsLayout()
    }

    private func paletteDidUpdate(_ palette: Palette) {
        for (i, tile) in configuration.viewModel.layout.tiles.enumerated() {
            let button = buttons[i]
            if case .video = tile.element {
                button.backgroundColor = .black
            } else {
                button.backgroundColor = palette.$loadingImagePlaceholder.uiColor
            }
        }
        setNeedsDisplay()
    }

    private var metrics: FeedViewMetrics {
        FeedViewMetrics(traitCollection: traitCollection)
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        let cornerRadius = traitCollection.horizontalSizeClass == .regular
            ? Constants.pictureCornerRadius
            : 0
        for button in buttons {
            button.layer.cornerRadius = cornerRadius
            button.imageView?.layer.cornerRadius = cornerRadius
        }
        for label in videoDurationLabels {
            label.layer.cornerRadius = cornerRadius
        }
        setNeedsDisplay()
    }

    private var topOffset: CGFloat {
        traitCollection.horizontalSizeClass == .regular ? 12 : 10
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let metrics = self.metrics
        var rect = metrics.mediaGridRect(
            postKind: configuration.postKind,
            proposedCellSize: bounds.size,
            layout: configuration.viewModel.layout,
        )
        rect.origin.y += topOffset
        
        let placement = configuration
            .viewModel
            .computeTilePlacement(in: rect, gap: metrics.mediaGridGap)

        for (i, rect) in placement.enumerated() {
            buttons[i].frame = rect

            let label = videoDurationLabels[i]
            var labelSize = label.sizeThatFits(rect.size)

            // add some insets
            labelSize.width += 10
            labelSize.height += 6

            videoDurationLabels[i].frame = CGRect(
                x: rect.maxX - 5 - labelSize.width,
                y: rect.maxY - 5 - labelSize.height,
                width: labelSize.width,
                height: labelSize.height
            )
        }
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let height = topOffset + metrics.mediaGridRect(
            postKind: configuration.postKind,
            proposedCellSize: size,
            layout: configuration.viewModel.layout,
        ).height + metrics.bottomOffset(before: configuration.nextItem)
        return CGSize(width: size.width, height: height)
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)

        drawRepostVerticalLines(
            postKind: configuration.postKind,
            topInset: 0,
            bottomInset: metrics.bottomOffset(before: configuration.nextItem),
            palette: configuration.palette.palette,
            traitCollection: traitCollection,
        )
    }
}

extension CGRect {
    init(_ rect: Rectangle) {
        self.init(x: rect.x, y: rect.y, width: rect.width, height: rect.height)
    }
}
