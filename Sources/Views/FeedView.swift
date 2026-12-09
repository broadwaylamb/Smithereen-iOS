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

    typealias DataSource =
        UICollectionViewDiffableDataSource<Newsfeed.Get.UpdateID, ItemIdentifier>

    @Lateinit
    private var dataSource: DataSource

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

    private static func createLayout(
        dataSource: Lateinit<DataSource>,
    ) -> UICollectionViewCompositionalLayout {
        let layout = UICollectionViewCompositionalLayout { sectionIndex, layoutEnv in
            .feedItemSection(
                dataSource: dataSource,
                layoutEnvironment: layoutEnv,
                insets: backgroundInsets(
                    traitCollection: layoutEnv.traitCollection,
                    sectionIndex: sectionIndex
                ),
                isWallPostFooter: {
                    switch $0.item {
                    case .footer:
                        true
                    default:
                        false
                    }
                }
            )
        }
        layout.registerDecorationView(
            ofKind: CollectionViewDecorationKind.feedSectionBackgroundView
        )
        return layout
    }

    init(
        viewModel: FeedViewModel,
        palette: PaletteHolder,
        environment: EnvironmentValues,
    ) {
        self.viewModel = viewModel
        self.palette = palette
        self.environment = environment
        let layout = Self.createLayout(dataSource: self._dataSource)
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

        cellFactory = FeedCellFactory(
            palette: palette,
            viewController: self,
            environment: { [unowned self] in self.environment },
            roundProfilePictures: { [unowned self] in self.roundProfilePictures },
            displayItemSelector: { [unowned self] in
                self.dataSource.itemIdentifier(for: $0)?.item
            },
            cellWidth: { [unowned self] in self.computeCellWidth() }
        )

        dataSource = UICollectionViewDiffableDataSource(
            collectionView: collectionView
        ) { [unowned self] collectionView, indexPath, itemIdentifier in
            cellFactory.dequeueReusableCell(
                in: collectionView,
                viewController: self,
                at: indexPath,
                item: itemIdentifier.item,
            )
        }

        viewModel.update(userInitiated: false) { [weak self] in
            self?.updateDataSource(animated: true)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.update(userInitiated: false) { [weak self] in
            self?.updateDataSource(animated: true)
        }
    }

    @objc private func pullToRefresh() {
        viewModel.update(userInitiated: true) { [weak self] in
            self?.topRefreshControl.endRefreshing()
            self?.updateDataSource(animated: true)
        }
    }

    private func updateDataSource(animated: Bool) {
        var snapshot =
            NSDiffableDataSourceSnapshot<Newsfeed.Get.UpdateID, ItemIdentifier>()
        for update in viewModel.updates {
            snapshot.appendSections([update.id])
            switch update.kind {
            case .post(let postViewModel):
                let items = postViewModel.displayItems.enumerated().map { (i, item) in
                    ItemIdentifier(updateID: update.id, itemIndex: i, item: item)
                }
                snapshot.appendItems(items, toSection: update.id)
            }
        }
        // TODO: Perform on background queue
        dataSource.apply(snapshot, animatingDifferences: animated)
    }

    private func computeCellWidth() -> CGFloat {
        let insets = Self.backgroundInsets(
            traitCollection: traitCollection,
            sectionIndex: 0,
        )
        return collectionView.bounds.width - insets.leading - insets.trailing
    }
}

extension NSCollectionLayoutSection {
    static func feedItemSection<SectionIdentifier, ItemIdentifier>(
        dataSource: Lateinit<UICollectionViewDiffableDataSource<SectionIdentifier, ItemIdentifier>>,
        layoutEnvironment: any NSCollectionLayoutEnvironment,
        insets: NSDirectionalEdgeInsets,
        isWallPostFooter: @escaping (ItemIdentifier) -> Bool,
    ) -> NSCollectionLayoutSection
        where SectionIdentifier: Hashable & Sendable,
              ItemIdentifier: Hashable & Sendable
    {
        let isWide = layoutEnvironment.traitCollection.horizontalSizeClass == .regular
        var configuration =
            UICollectionLayoutListConfiguration(appearance: .grouped)
        configuration.itemSeparators(dataSource) { itemIdentifier, _, config in
            config.bottomSeparatorVisibility = .hidden
            if isWide && isWallPostFooter(itemIdentifier) {
                let metrics =
                    FeedViewMetrics(traitCollection: layoutEnvironment.traitCollection)
                config.topSeparatorInsets = metrics.footerSeparatorInsets
                config.topSeparatorVisibility = .visible
            } else {
                config.topSeparatorVisibility = .hidden
            }
        }

        let section = NSCollectionLayoutSection.list(
            using: configuration,
            layoutEnvironment: layoutEnvironment
        )

        let sectionBackgroundDecoration = NSCollectionLayoutDecorationItem
            .background(elementKind: .feedSectionBackgroundView)

        sectionBackgroundDecoration.contentInsets = insets
        section.decorationItems = [sectionBackgroundDecoration]
        section.contentInsets = insets

        return section
    }
}

extension FeedViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(
        _ collectionView: UICollectionView,
        prefetchItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            if let item = dataSource.itemIdentifier(for: indexPath)?.item {
                cellFactory.prefetchDisplayItem(item)
            }
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cancelPrefetchingForItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            if let item = dataSource.itemIdentifier(for: indexPath)?.item {
                item.cancelPrefetching()
            }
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
