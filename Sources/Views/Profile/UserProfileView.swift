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

import SmithereenAPI
import SwiftUI

struct UserProfileView: View {
    @StateObject private var viewModel: UserProfileViewModel
    @StateObject private var wallViewModel: WallViewModel

    @EnvironmentObject private var palette: PaletteHolder

    init(
        userID: UserID?,
        api: any APIService,
        db: SmithereenDatabase,
        errorObserver: ErrorObserver,
    ) {
        _viewModel = StateObject(
            wrappedValue: UserProfileViewModel(userID: userID, db: db)
        )
        let wallMode = (try? db.getUser(userID)?.wallDefault) ?? .owner
        _wallViewModel = StateObject(
            wrappedValue: WallViewModel(
                api: api,
                db: db,
                ownerID: userID.map(ActorID.init),
                wallMode: wallMode,
                errorObserver: errorObserver,
            )
        )
    }

    var body: some View {
        ProfileViewControllerAdaptor(viewModel: viewModel, wallViewModel: wallViewModel)
            .ignoresSafeArea()
            .background(palette.feedBackground)
            .colorScheme(.light)
            .navigationTitle(Text(verbatim: viewModel.firstName))
            .navigationBarStyleSmithereen()
    }
}

private final class ProfileViewController: UIViewController {
    private let viewModel: UserProfileViewModel
    private let wallViewModel: WallViewModel
    private let palette: PaletteHolder

    var roundProfilePictures = AppStorageKey.roundProfilePictures.defaultValue
    var environment: EnvironmentValues

    typealias Registration<T> = UICollectionView.CellRegistration<UICollectionViewCell, T>

    /// When the horizontal size class is regular (e.g. full screen on iPad),
    /// this is the narrow column that contains the profile picture, counters, photo
    /// albums etc.
    ///
    /// When the horizontal size class is compact, this collection view is hidden
    ///
    /// Scrolling for ``avatarCollectionView`` and ``wallCollectionView`` is synchronized,
    /// so they look like a monolithic view.
    ///
    /// This seems much easier than implementing a custom collection view layout with
    /// Pinterest-like (aka waterfall) cell positioning, considering that cells
    /// can never move from one column to another.
    private let avatarCollectionView: CollectionViewWithUnlockedGestureRecognizer

    /// When the horizontal size class is regular (e.g. full screen on iPad),
    /// this is the whide column that contains the user's bio and the wall.
    ///
    /// When the horizontal size class is compact, this becomes the only collection view.
    /// It then displays the profile picture and counters too.
    private let wallCollectionView: CollectionViewWithUnlockedGestureRecognizer

    enum WallColumnSectionIdentifier: Hashable {
        case compactProfileInfo
        case wallModeSelector
        case post(WallPostID)
    }

    enum WallColumnItemIdentifier: Hashable {
        case compactProfileHeader
        case compactProfileCounters([ProfileCounter])
        case wallModeSelector
        case post(postID: WallPostID, index: Int, FeedDisplayItem)

        static func == (lhs: Self, rhs: Self) -> Bool {
            switch (lhs, rhs) {
            case (.compactProfileHeader, .compactProfileHeader),
                (.compactProfileCounters, .compactProfileCounters):
                true
            case (.post(let id1, let i1, _), .post(let id2, let i2, _)):
                id1 == id2 && i1 == i2
            default:
                false
            }
        }

        func hash(into hasher: inout Hasher) {
            switch self {
            case .compactProfileHeader:
                hasher.combine(-1)
            case .compactProfileCounters:
                hasher.combine(-2)
            case .wallModeSelector:
                hasher.combine(-3)
            case .post(let id, let i, _):
                hasher.combine(id)
                hasher.combine(i)
            }
        }
    }

    typealias WallColumnDataSource = UICollectionViewDiffableDataSource<
        WallColumnSectionIdentifier,
        WallColumnItemIdentifier
    >

    @Lateinit
    private var wallColumnDataSource: WallColumnDataSource

    private lazy var avatarCollectionViewConstraints: [NSLayoutConstraint] = [
        avatarCollectionView.widthAnchor
            .constraint(equalToConstant: 213),
        avatarCollectionView.topAnchor
            .constraint(equalTo: view.topAnchor),
        avatarCollectionView.bottomAnchor
            .constraint(equalTo: view.bottomAnchor),
        avatarCollectionView.leadingAnchor
            .constraint(equalTo: view.leadingAnchor),
        avatarCollectionView.trailingAnchor
            .constraint(equalTo: wallCollectionView.leadingAnchor)
    ]

    var postCellFactory: FeedCellFactory!

    private static func createWallCollectionViewLayout(
        dataSource: Lateinit<WallColumnDataSource>,
    ) -> UICollectionViewCompositionalLayout {
        func isCompactProfileHeader(_ indexPath: IndexPath) -> Bool {
            switch dataSource.wrappedValue.itemIdentifier(for: indexPath) {
            case .compactProfileHeader:
                true
            default:
                false
            }
        }

        let layout = UICollectionViewCompositionalLayout { sectionIndex, layoutEnv in
            let isWide = layoutEnv.traitCollection.horizontalSizeClass == .regular
            let sectionIdentifier = dataSource
                .wrappedValue
                .sectionIdentifier(for: sectionIndex)!
            let topInset: CGFloat =
                switch sectionIdentifier {
                case .compactProfileInfo:
                    11
                case .wallModeSelector where !isWide:
                    // Spacing between the header and the wall mode selector
                    19
                case .wallModeSelector, .post:
                    0
                }
            let insets = NSDirectionalEdgeInsets(
                top: topInset,
                leading: isWide ? 13 : 0,
                bottom: isWide ? 13 : 2, // Inter-section spacing
                trailing: isWide ? 13 : 0,
            )
            if case .post = dataSource.wrappedValue.sectionIdentifier(for: sectionIndex) {
                return .feedItemSection(
                    layoutEnvironment: layoutEnv,
                    insets: insets,
                    isWallPostFooter: { indexPath in
                        switch dataSource.wrappedValue.itemIdentifier(for: indexPath) {
                        case .post(_, _, .footer(_)):
                            true
                        default:
                            false
                        }
                    }
                )
            }
            var configuration =
                UICollectionLayoutListConfiguration(appearance: .grouped)
            configuration.itemSeparatorHandler = { indexPath, config in
                var config = config
                config.topSeparatorVisibility = .hidden
                if isCompactProfileHeader(indexPath) {
                    config.bottomSeparatorInsets = .zero
                    config.bottomSeparatorInsets.leading = 7
                    config.bottomSeparatorVisibility = .visible
                } else {
                    config.bottomSeparatorVisibility = .hidden
                }

                return config
            }

            let section = NSCollectionLayoutSection.list(
                using: configuration,
                layoutEnvironment: layoutEnv
            )

            let sectionBackgroundDecoration = NSCollectionLayoutDecorationItem
                .background(elementKind: .feedSectionBackgroundView)

            sectionBackgroundDecoration.contentInsets = insets

            if isWide && sectionIdentifier == .wallModeSelector {
                section.decorationItems = []
            } else {
                section.decorationItems = [sectionBackgroundDecoration]
            }

            section.contentInsets = insets

            return section
        }
        layout.registerDecorationView(ofKind: CollectionViewDecorationKind.feedSectionBackgroundView)
        return layout
    }

    init(
        viewModel: UserProfileViewModel,
        wallViewModel: WallViewModel,
        palette: PaletteHolder,
        environment: EnvironmentValues
    ) {
        self.viewModel = viewModel
        self.wallViewModel = wallViewModel
        self.palette = palette
        self.environment = environment
        avatarCollectionView = CollectionViewWithUnlockedGestureRecognizer(
            frame: .zero,
            collectionViewLayout: Self // TODO: Use a separate layout
                .createWallCollectionViewLayout(dataSource: self._wallColumnDataSource)
        )
        wallCollectionView = CollectionViewWithUnlockedGestureRecognizer(
            frame: .zero,
            collectionViewLayout: Self
                .createWallCollectionViewLayout(dataSource: self._wallColumnDataSource)
        )
        super.init(nibName: nil, bundle: nil)
        avatarCollectionView.otherCollectionView = wallCollectionView
        wallCollectionView.otherCollectionView = avatarCollectionView
        wallCollectionView.prefetchDataSource = self
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.addSubview(wallCollectionView)
        wallCollectionView.translatesAutoresizingMaskIntoConstraints = false
        wallCollectionView.backgroundColor = nil
        NSLayoutConstraint.activate([
            wallCollectionView.topAnchor.constraint(equalTo: view.topAnchor),
            wallCollectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            wallCollectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor)
                // If avatarCollectionView is visible, this constraint must not be taken
                // into account.
                .setPriority(.defaultLow),
            wallCollectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        let compactProfileHeaderRegistration = Registration<()> { [unowned self] _, _ in
            UIHostingConfigurationPolyfill(parentViewController: self) {
                UserProfileHeaderView(
                    profilePicture: viewModel.profilePictureSizes,
                    fullName: viewModel.fullName,
                    onlineOrLastSeen: viewModel.onlineOrLastSeen,
                    ageAndPlace: viewModel.ageAndPlace,
                )
            }
            .margins(.all, 0)
        }

        let compactProfileCountersRegistration =
            Registration<[ProfileCounter]> { [unowned self] _, counters in
                UIHostingConfigurationPolyfill(parentViewController: self) {
                    ProfileCountersView(counters: counters)
                }
                .margins(.all, 0)
            }

        let wallSelectorRegistration = Registration<()> { [unowned self] _, _ in
            UIHostingConfigurationPolyfill(parentViewController: self) {
                WallSelectorView(
                    actor: viewModel.isMe
                        ? .me
                        : .user(
                            firstNameGenitive: viewModel.firstNameGenitive,
                            canSeeAllPosts: viewModel.canSeeAllPosts,
                        ),
                    selectedMode: Binding(wallViewModel, keyPath: \.wallMode),
                )
            }
            .margins(.all, 0)
        }

        postCellFactory = FeedCellFactory(
            palette: palette,
            viewController: self,
            environment: { [unowned self] in self.environment },
            roundProfilePictures: { [unowned self] in self.roundProfilePictures },
            displayItemSelector: { [unowned self] in
                switch self.wallColumnDataSource.itemIdentifier(for: $0) {
                case .post(_, _, let item):
                    item
                default:
                    nil
                }
            },
            cellWidth: { [unowned self] in self.computeCellWidth() },
        )

        wallColumnDataSource = WallColumnDataSource(
            collectionView: wallCollectionView,
        ) { [unowned self] collectionView, indexPath, itemIdentifier in
            switch itemIdentifier {
            case .compactProfileHeader:
                collectionView.dequeueConfiguredReusableCell(
                    using: compactProfileHeaderRegistration,
                    for: indexPath,
                    item: (),
                )
            case .compactProfileCounters(let counters):
                collectionView.dequeueConfiguredReusableCell(
                    using: compactProfileCountersRegistration,
                    for: indexPath,
                    item: counters,
                )
            case .wallModeSelector:
                collectionView.dequeueConfiguredReusableCell(
                    using: wallSelectorRegistration,
                    for: indexPath,
                    item: (),
                )
            case .post(_, _, let item):
                postCellFactory.dequeueReusableCell(
                    in: collectionView,
                    viewController: self,
                    at: indexPath,
                    item: item,
                )
            }
        }

        wallCollectionView.removeGestureRecognizer(wallCollectionView.panGestureRecognizer)
        view.addGestureRecognizer(wallCollectionView.panGestureRecognizer)
        avatarCollectionView.removeGestureRecognizer(avatarCollectionView.panGestureRecognizer)
        view.addGestureRecognizer(avatarCollectionView.panGestureRecognizer)

        avatarCollectionView.backgroundColor = nil
        avatarCollectionView.translatesAutoresizingMaskIntoConstraints = false
        addOrRemoveAvatarCollectionView()

        wallViewModel.update {
            self.updateAvatarColumnDataSource(animated: true)
            self.updateWallColumnDataSource(animated: true)
        }
    }

    private func updateAvatarColumnDataSource(animated: Bool) {
        // TODO: Update the avatar column
    }

    private func updateWallColumnDataSource(animated: Bool) {
        var snapshot = NSDiffableDataSourceSnapshot<WallColumnSectionIdentifier, WallColumnItemIdentifier>()

        snapshot.appendSections([.compactProfileInfo, .wallModeSelector])
        snapshot.appendItems(
            viewModel.displayItems.map {
                switch $0 {
                case .header:
                    .compactProfileHeader
                case .counters(let counters):
                    .compactProfileCounters(counters)
                }
            },
            toSection: .compactProfileInfo,
        )
        snapshot.appendItems([.wallModeSelector], toSection: .wallModeSelector)

        snapshot.appendSections(wallViewModel.filteredPosts.map { .post($0.id) })
        for post in wallViewModel.filteredPosts {
            snapshot.appendItems(
                post.displayItems.enumerated().map { (i, item) in
                    .post(postID: post.id, index: i, item)
                },
                toSection: .post(post.id)
            )
        }
        wallColumnDataSource.apply(snapshot, animatingDifferences: animated)
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)

        if previous?.horizontalSizeClass != traitCollection.horizontalSizeClass {
            addOrRemoveAvatarCollectionView()
        }
    }

    private func addOrRemoveAvatarCollectionView() {
        if traitCollection.horizontalSizeClass == .regular {
            view.addSubview(avatarCollectionView)
            NSLayoutConstraint.activate(avatarCollectionViewConstraints)
        } else {
            NSLayoutConstraint.deactivate(avatarCollectionViewConstraints)
            avatarCollectionView.removeFromSuperview()
        }
    }

    private func computeCellWidth() -> CGFloat {
        // TODO: Account for insets
        return wallCollectionView.bounds.width
    }
}

extension ProfileViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(
        _ collectionView: UICollectionView,
        prefetchItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            if collectionView === wallCollectionView {
                switch wallColumnDataSource.itemIdentifier(for: indexPath) {
                case .post(_, _, let item):
                    postCellFactory.prefetchDisplayItem(item)
                default:
                    break
                }
            }
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cancelPrefetchingForItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            if collectionView === wallCollectionView {
                switch wallColumnDataSource.itemIdentifier(for: indexPath) {
                case .post(_, _, let item):
                    item.cancelPrefetching()
                default:
                    break
                }
            }
        }
    }
}

private final class CollectionViewWithUnlockedGestureRecognizer: UICollectionView, UIGestureRecognizerDelegate {
    weak var otherCollectionView: UICollectionView?

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        otherGestureRecognizer == otherCollectionView?.panGestureRecognizer
    }
}

private struct ProfileViewControllerAdaptor: UIViewControllerRepresentable {
    @ObservedObject var viewModel: UserProfileViewModel
    @ObservedObject var wallViewModel: WallViewModel

    @EnvironmentObject var palette: PaletteHolder
    @AppStorage(.roundProfilePictures) var roundProfilePictures

    func makeUIViewController(context: Context) -> ProfileViewController {
        ProfileViewController(
            viewModel: viewModel,
            wallViewModel: wallViewModel,
            palette: palette,
            environment: context.environment
        )
    }

    func updateUIViewController(_ uiViewController: ProfileViewController, context: Context) {
        uiViewController.environment = context.environment
        uiViewController.roundProfilePictures = roundProfilePictures
    }
}
