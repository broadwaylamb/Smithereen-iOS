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
import Combine
import SmithereenAPI

struct FeedView: View {
    @ObservedObject var viewModel: FeedViewModel

    @EnvironmentObject private var palette: PaletteHolder

    @State private var composePostShown = false

    var body: some View {
        FeedViewControllerAdaptor(viewModel: viewModel)
            .ignoresSafeArea()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        composePostShown = true
                    } label: {
                        Image(.composePost)
                    }
                    .tint(Color.white)
                }
                .disableLiquidShit()
            }
            .sheet(isPresented: $composePostShown) {
                ComposePostView(
                    "New Post",
                    placeholder: "What's new?",
                    viewModel: viewModel.createComposePostViewModel(
                        isShown: $composePostShown,
                    ),
                )
            }
            .background(palette.feedBackground)
            .colorScheme(.light)
    }
}

private final class FeedViewController: UICollectionViewController {
    private let viewModel: FeedViewModel
    private let palette: PaletteHolder
    var roundProfilePictures = AppStorageKey.roundProfilePictures.defaultValue
    var environment: EnvironmentValues

    private let topRefreshControl = UIRefreshControl()

    private var cellFactory: FeedCellFactory!

    private nonisolated static func backgroundInsets(
        traitCollection: UITraitCollection,
        sectionIndex: Int,
    ) -> NSDirectionalEdgeInsets {
        let isWide = traitCollection.horizontalSizeClass == .regular
        return NSDirectionalEdgeInsets(
            top: isWide && sectionIndex == 0 ? 16 : 0,
            leading: isWide ? 24 : 0,
            bottom: isWide ? 13 : 2, // Inter-section spacing
            trailing: isWide ? 24 : 0,
        )
    }

    private static func createLayout() -> UICollectionViewCompositionalLayout {
        let layout = UICollectionViewCompositionalLayout { sectionIndex, layoutEnv in
            let itemLayoutSize = NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .estimated(100),
            )
            let item = NSCollectionLayoutItem(layoutSize: itemLayoutSize)
            let group = NSCollectionLayoutGroup.vertical(
                layoutSize: itemLayoutSize,
                subitems: [item],
            )
            let section = NSCollectionLayoutSection(group: group)

            let sectionBackgroundDecoration = NSCollectionLayoutDecorationItem
                .background(elementKind: .feedSectionBackgroundView)

            sectionBackgroundDecoration.contentInsets = backgroundInsets(
                traitCollection: layoutEnv.traitCollection,
                sectionIndex: sectionIndex
            )
            section.decorationItems = [sectionBackgroundDecoration]

            section.contentInsets = sectionBackgroundDecoration.contentInsets
            return section
        }
        layout.registerDecorationView(
            ofKind: CollectionViewDecorationKind.feedSectionBackgroundView
        )
        return layout
    }

    struct ItemIdentifier: Hashable {
        var updateID: Newsfeed.Get.UpdateID
        var itemIndex: Int
        var item: FeedDisplayItem

        static func == (lhs: ItemIdentifier, rhs: ItemIdentifier) -> Bool {
            lhs.updateID == rhs.updateID && lhs.itemIndex == rhs.itemIndex
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(updateID)
            hasher.combine(itemIndex)
        }
    }

    init(
        viewModel: FeedViewModel,
        palette: PaletteHolder,
        environment: EnvironmentValues,
    ) {
        self.viewModel = viewModel
        self.palette = palette
        self.environment = environment
        let layout = Self.createLayout()
        super.init(collectionViewLayout: layout)
        topRefreshControl
            .addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.prefetchDataSource = self
        collectionView.backgroundColor = nil
        collectionView.refreshControl = topRefreshControl

        viewModel.update(userInitiated: false) { [weak self] in
            self?.collectionView.reloadData() // FIXME: reloadData is bad!
        }

        cellFactory = FeedCellFactory(
            palette: palette,
            viewController: self,
            environment: { [unowned self] in self.environment },
            roundProfilePictures: { [unowned self] in self.roundProfilePictures },
            displayItemSelector: { [unowned self] in self.displayItem(forIndexPath: $0) },
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.update(userInitiated: false)
    }

    @objc private func pullToRefresh() {
        viewModel.update(userInitiated: true) {
            self.topRefreshControl.endRefreshing()
        }
    }

    private func displayItem(
        forIndexPath indexPath: IndexPath,
    ) -> FeedDisplayItem {
        let feedUpdate = viewModel.updates[indexPath.section]
        return feedUpdate.displayItems[indexPath.item]
    }

    private func computeCellWidth(at indexPath: IndexPath) -> CGFloat {
        let insets = Self.backgroundInsets(
            traitCollection: traitCollection,
            sectionIndex: indexPath.section,
        )
        return collectionView.bounds.width - insets.leading - insets.trailing
    }

    // MARK: UICollectionViewDataSource

    override func numberOfSections(in collectionView: UICollectionView) -> Int {
        return viewModel.updates.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int,
    ) -> Int {
        viewModel.updates[section].displayItems.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath,
    ) -> UICollectionViewCell {
        self.collectionView(collectionView, prefetchItemsAt: [indexPath])
        return cellFactory.dequeueReusableCell(
            in: collectionView,
            viewController: self,
            at: indexPath,
            item: displayItem(forIndexPath: indexPath),
        )
    }
}

extension FeedViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(
        _ collectionView: UICollectionView,
        prefetchItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            cellFactory.prefetchDisplayItem(
                displayItem(forIndexPath: indexPath),
                traitCollection: traitCollection
            ) {
                computeCellWidth(at: indexPath)
            }
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cancelPrefetchingForItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            displayItem(forIndexPath: indexPath).cancelPrefetching()
        }
    }
}

private struct FeedViewControllerAdaptor: UIViewControllerRepresentable {
    @ObservedObject var viewModel: FeedViewModel
    @EnvironmentObject var palette: PaletteHolder
    @AppStorage(.roundProfilePictures) var roundProfilePictures

    func makeUIViewController(context: Context) -> FeedViewController {
        FeedViewController(
            viewModel: viewModel,
            palette: palette,
            environment: context.environment,
        )
    }

    func updateUIViewController(
        _ uiViewController: FeedViewController,
        context: Context
    ) {
        uiViewController.environment = context.environment
        uiViewController.roundProfilePictures = roundProfilePictures
    }
}


#Preview {
    let api = MockApi()
    let errorObserver = ErrorObserver()
    let vm = FeedViewModel(
        api: api,
        db: try! .createInMemory(),
        errorObserver: errorObserver,
    )
    FeedView(viewModel: vm)
        .environmentObject(PaletteHolder())
        .environmentObject(ErrorObserver())
        .prefireIgnored()
}
