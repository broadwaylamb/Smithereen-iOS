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
    var palette: PaletteHolder
    var environment: EnvironmentValues
    var roundProfilePictures: Bool
    var traitCollection: UITraitCollection

    @MainActor
    func dequeueReusableCell(
        in collectionView: UICollectionView,
        viewController: UIViewController,
        at indexPath: IndexPath,
        displayItemSelector: (IndexPath) -> FeedDisplayItem,
    ) -> UICollectionViewCell {
        let currentDisplayItem = displayItemSelector(indexPath)
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: currentDisplayItem.cellReuseIdentifier,
            for: indexPath
        )
        switch currentDisplayItem {
        case .header(let postViewModel, let postKind, let profilePictureViewModel):
            cell.contentConfiguration = FeedItemHeaderView.Configuration(
                viewModel: postViewModel.value,
                profilePictureViewModel: profilePictureViewModel,
                postKind: postKind,
                palette: palette,
                roundProfilePictures: roundProfilePictures,
                environment: environment,
            )
            return cell
        case .textBlock(let postKind, let block):
            cell.contentConfiguration = PostTextBlockView.Configuration(
                postKind: postKind,
                block: block,
                previousItem: displayItemSelector(
                    IndexPath(item: indexPath.item - 1, section: indexPath.section)
                ),
                palette: palette,
                traitCollection: traitCollection,
                environment: environment,
            )
            return cell
        case .mediaGrid(let postKind, let mediaGridViewModel):
            cell.contentConfiguration = MediaGridView.Configuration(
                postKind: postKind,
                viewModel: mediaGridViewModel,
                palette: palette,
            )
            return cell
        case .footer(let postViewModel):
            cell.contentConfiguration =
            UIHostingConfigurationPolyfill(parentViewController: viewController) {
                PostFooterView(viewModel: postViewModel.value)
            }
            .margins(.all, 0)
            return cell
        }
    }

    @MainActor
    func prefetchDisplayItem(
        _ displayItem: FeedDisplayItem,
        computeCellWidth: () -> CGFloat
    ) {
        let metrics = FeedViewMetrics(traitCollection: traitCollection)
        switch displayItem {
        case .header(_, let postKind, let profilePictureViewModel):
            profilePictureViewModel.loadImage(
                fitting: metrics.profilePictureSize(postKind: postKind),
                displayScale: traitCollection.displayScale,
            )
        case .textBlock:
            break
        case .mediaGrid(let postKind, let mediaGridViewModel):
            let cellWidth = computeCellWidth()
            mediaGridViewModel.loadPreviews(
                baseSize: metrics.mediaGridRect(
                    postKind: postKind,
                    proposedCellSize: CGSize(
                        width: cellWidth,
                        height: .greatestFiniteMagnitude
                    ),
                    layout: mediaGridViewModel.layout,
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
    var cellReuseIdentifier: CellReuseIdentifier<UICollectionViewCell> {
        switch self {
        case .header:
            return .feedItemHeader
        case .textBlock:
            return .postTextBlock
        case .mediaGrid:
            return .mediaGrid
        case .footer:
            return .postFooter
        }
    }

    @MainActor
    func cancelPrefetching() {
        switch self {
        case .header(_, _, let profilePictureViewModel):
            profilePictureViewModel.cancelLoading()
        case .textBlock:
            break
        case .mediaGrid(_, let mediaGridViewModel):
            mediaGridViewModel.cancelLoadingPreviews()
        case .footer:
            break
        }
    }
}

extension CellReuseIdentifier<UICollectionViewCell> {
    static let feedItemHeader = Self(rawValue: "feedItemHeader")
    static let postTextBlock = Self(rawValue: "postTextBlock")
    static let mediaGrid = Self(rawValue: "mediaGrid")
    static let postFooter = Self(rawValue: "postFooter")
}

extension UICollectionView {
    func registerCellIdentifiersForFeedDisplayItems() {
        registerReuseIdentifiers(
            CellReuseIdentifier.feedItemHeader,
            CellReuseIdentifier.postTextBlock,
            CellReuseIdentifier.mediaGrid,
            CellReuseIdentifier.postFooter,
        )
    }
}
