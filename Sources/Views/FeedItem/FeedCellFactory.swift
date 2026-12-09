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
import SwiftUI

struct FeedCellFactory {
    var headerRegistration: CellRegistration<FeedDisplayItem.Header>
    var textBlockRegistration: CellRegistration<FeedDisplayItem.TextBlock>
    var mediaGridRegistration: CellRegistration<FeedDisplayItem.MediaGrid>
    var footerRegistration: CellRegistration<FeedDisplayItem.Footer>

    @MainActor
    init(palette: PaletteHolder,
         viewController: UIViewController,
         environment: @escaping () -> EnvironmentValues,
         roundProfilePictures: @escaping () -> Bool,
         displayItemSelector: @escaping (IndexPath) -> FeedDisplayItem,
    ) {
        headerRegistration = CellRegistration { _, item in
            FeedItemHeaderView.Configuration(
                viewModel: item.postViewModel,
                profilePictureViewModel: item.profilePictureViewModel,
                postKind: item.postKind,
                palette: palette,
                roundProfilePictures: roundProfilePictures(),
                environment: environment(),
            )
        }
        textBlockRegistration = CellRegistration { indexPath, item in
            PostTextBlockView.Configuration(
                postKind: item.postKind,
                block: item.block,
                previousItem: displayItemSelector(
                    IndexPath(item: indexPath.item - 1, section: indexPath.section)
                ),
                palette: palette,
                traitCollection: viewController.traitCollection,
                environment: environment(),
            )
        }
        mediaGridRegistration = CellRegistration { _, item in
            MediaGridView.Configuration(
                postKind: item.postKind,
                viewModel: item.viewModel,
                palette: palette,
            )
        }
        footerRegistration = CellRegistration { _, item in
            UIHostingConfigurationPolyfill(parentViewController: viewController) {
                PostFooterView(viewModel: item.postViewModel)
            }
            .margins(.all, 0)
        }
    }

    @MainActor
    func dequeueReusableCell(
        in collectionView: UICollectionView,
        viewController: UIViewController,
        at indexPath: IndexPath,
        item: FeedDisplayItem,
    ) -> UICollectionViewCell {
        switch item {
        case .header(let header):
            collectionView.dequeueConfiguredReusableCell(
                using: headerRegistration,
                for: indexPath,
                item: header,
            )
        case .textBlock(let textBlock):
            collectionView.dequeueConfiguredReusableCell(
                using: textBlockRegistration,
                for: indexPath,
                item: textBlock,
            )
        case .mediaGrid(let mediaGrid):
            collectionView.dequeueConfiguredReusableCell(
                using: mediaGridRegistration,
                for: indexPath,
                item: mediaGrid,
            )
        case .footer(let footer):
            collectionView.dequeueConfiguredReusableCell(
                using: footerRegistration,
                for: indexPath,
                item: footer,
            )
        }
    }

    @MainActor
    func prefetchDisplayItem(
        _ displayItem: FeedDisplayItem,
        traitCollection: UITraitCollection,
        computeCellWidth: () -> CGFloat
    ) {
        let metrics = FeedViewMetrics(traitCollection: traitCollection)
        switch displayItem {
        case .header(let item):
            item.profilePictureViewModel.loadImage(
                fitting: metrics.profilePictureSize(postKind: item.postKind),
                displayScale: traitCollection.displayScale,
            )
        case .textBlock:
            break
        case .mediaGrid(let item):
            let cellWidth = computeCellWidth()
            item.viewModel.loadPreviews(
                baseSize: metrics.mediaGridRect(
                    postKind: item.postKind,
                    proposedCellSize: CGSize(
                        width: cellWidth,
                        height: .greatestFiniteMagnitude
                    ),
                    layout: item.viewModel.layout,
                ).size,
                gap: metrics.mediaGridGap,
                displayScale: traitCollection.displayScale,
            )
        case .footer:
            break
        }
    }
}

extension FeedDisplayItem {
    @MainActor
    func cancelPrefetching() {
        switch self {
        case .header(let item):
            item.profilePictureViewModel.cancelLoading()
        case .textBlock:
            break
        case .mediaGrid(let item):
            item.viewModel.cancelLoadingPreviews()
        case .footer:
            break
        }
    }
}
