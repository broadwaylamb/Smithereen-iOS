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
        _ viewModel: UserProfileViewModel,
        _ wallViewModel: WallViewModel,
    ) -> UICollectionViewCompositionalLayout {
        func isCompactProfileHeader(_ indexPath: IndexPath) -> Bool {
            indexPath.section == 0 && indexPath.item < viewModel.displayItems.count - 1
        }

        let layout = UICollectionViewCompositionalLayout { sectionIndex, layoutEnv in
            let isWide = layoutEnv.traitCollection.horizontalSizeClass == .regular
            let topInset: CGFloat =
                switch sectionIndex {
                case 0 where isWide:
                    11
                case wallViewModel.wallModeSelectorSectionIndex where !isWide:
                    // Spacing between the header and the wall mode selector
                    19
                default:
                    0
                }
            let insets = NSDirectionalEdgeInsets(
                top: topInset,
                leading: isWide ? 13 : 0,
                bottom: isWide ? 13 : 2, // Inter-section spacing
                trailing: isWide ? 13 : 0,
            )
            if sectionIndex > wallViewModel.wallModeSelectorSectionIndex {
                return .feedItemSection(
                    layoutEnvironment: layoutEnv,
                    insets: insets,
                    isWallPostFooter: { indexPath in
                        indexPath.section >= 2 && indexPath.item == wallViewModel
                            .filteredPosts[indexPath.section - 2]
                            .displayItems
                            .count - 1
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

            if isWide && sectionIndex == wallViewModel.wallModeSelectorSectionIndex {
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
                .createWallCollectionViewLayout(viewModel, wallViewModel)
        )
        wallCollectionView = CollectionViewWithUnlockedGestureRecognizer(
            frame: .zero,
            collectionViewLayout: Self
                .createWallCollectionViewLayout(viewModel, wallViewModel)
        )
        super.init(nibName: nil, bundle: nil)
        avatarCollectionView.otherCollectionView = wallCollectionView
        wallCollectionView.otherCollectionView = avatarCollectionView
        wallCollectionView.dataSource = self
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

        wallCollectionView.registerReuseIdentifiers(
            CellReuseIdentifier.profileHeader,
            CellReuseIdentifier.profileCounters,
            CellReuseIdentifier.wallSelector,
        )
        wallCollectionView.removeGestureRecognizer(wallCollectionView.panGestureRecognizer)
        view.addGestureRecognizer(wallCollectionView.panGestureRecognizer)
        avatarCollectionView.removeGestureRecognizer(avatarCollectionView.panGestureRecognizer)
        view.addGestureRecognizer(avatarCollectionView.panGestureRecognizer)

        avatarCollectionView.backgroundColor = nil
        avatarCollectionView.translatesAutoresizingMaskIntoConstraints = false
        addOrRemoveAvatarCollectionView()

        wallViewModel.update {
            self.avatarCollectionView.reloadData()
            self.wallCollectionView.reloadData() // FIXME: reloadData is bad!
        }

        postCellFactory = FeedCellFactory(
            palette: palette,
            viewController: self,
            environment: { [unowned self] in self.environment },
            roundProfilePictures: { [unowned self] in self.roundProfilePictures },
            displayItemSelector: { [unowned self] in
                self.postDisplayItem(forIndexPath: $0)
            },
            cellWidth: { [unowned self] in self.computeCellWidth() },
        )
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

extension ProfileViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1 // header
             + 1 // wall selector
             + wallViewModel.filteredPosts.count
    }

    func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {
        switch section {
        case 0:
            viewModel.displayItems.count
        case wallViewModel.wallModeSelectorSectionIndex:
            1
        default:
            wallViewModel.filteredPosts[section - 2].displayItems.count
        }
    }

    private func headerDisplayItem(
        for indexPath: IndexPath
    ) -> UserProfileViewModel.DisplayItem? {
        if indexPath.section != 0 {
            return nil
        }
        return viewModel.displayItems[indexPath.item]
    }

    private func postDisplayItem(
        forIndexPath indexPath: IndexPath,
    ) -> FeedDisplayItem? {
        if indexPath.section <= 1 {
            return nil
        }
        let postViewModel = wallViewModel.filteredPosts[indexPath.section - 2]
        return postViewModel.displayItems[indexPath.item]
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        self.collectionView(collectionView, prefetchItemsAt: [indexPath])
        switch indexPath.section {
        case 0:
            switch headerDisplayItem(for: indexPath)! {
            case .header:
                let cell = collectionView.dequeueReusableCell(
                    withReuseIdentifier: .profileHeader,
                    for: indexPath
                )
                cell.contentConfiguration =
                    UIHostingConfigurationPolyfill(parentViewController: self) {
                        UserProfileHeaderView(
                            profilePicture: viewModel.profilePictureSizes,
                            fullName: viewModel.fullName,
                            onlineOrLastSeen: viewModel.onlineOrLastSeen,
                            ageAndPlace: viewModel.ageAndPlace,
                        )
                    }
                    .margins(.all, 0)
                return cell
            case .counters(let counters):
                let cell = collectionView.dequeueReusableCell(
                    withReuseIdentifier: .profileHeader,
                    for: indexPath
                )
                cell.contentConfiguration =
                    UIHostingConfigurationPolyfill(parentViewController: self) {
                        ProfileCountersView(counters: counters)
                    }
                    .margins(.all, 0)
                return cell
            }
        case wallViewModel.wallModeSelectorSectionIndex:
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: .wallSelector,
                for: indexPath
            )
            cell.contentConfiguration =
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
            return cell
        default:
            return postCellFactory.dequeueReusableCell(
                in: wallCollectionView,
                viewController: self,
                at: indexPath,
                item: postDisplayItem(forIndexPath: indexPath)!,
            )
        }
    }
}

extension ProfileViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(
        _ collectionView: UICollectionView,
        prefetchItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            if let postItem = postDisplayItem(forIndexPath: indexPath) {
                postCellFactory.prefetchDisplayItem(postItem)
            }
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cancelPrefetchingForItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            postDisplayItem(forIndexPath: indexPath)?.cancelPrefetching()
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

private extension CellReuseIdentifier<UICollectionViewCell> {
    static let profileHeader = Self(rawValue: "profileHeader")
    static let profileCounters = Self(rawValue: "profileCounters")
    static let wallSelector = Self(rawValue: "wallSelector")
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
