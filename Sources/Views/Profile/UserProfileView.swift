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
            .colorScheme(.light)
            .navigationTitle(Text(verbatim: viewModel.firstName))
            .navigationBarStyleSmithereen()
    }
}

private final class ProfileViewController: UICollectionViewController {
    private let viewModel: UserProfileViewModel
    private let wallViewModel: WallViewModel
    private let palette: PaletteHolder

    var roundProfilePictures = AppStorageKey.roundProfilePictures.defaultValue
    var environment: EnvironmentValues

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

            sectionBackgroundDecoration.contentInsets = NSDirectionalEdgeInsets(
                top: 0,
                leading: 0,
                bottom: 0,
                trailing: 0,
            )
            section.decorationItems = [sectionBackgroundDecoration]
            return section
        }
        layout.registerDecorationView(ofKind: .feedSectionBackgroundView)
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
        super.init(collectionViewLayout: Self.createLayout())
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.registerCellIdentifiersForFeedDisplayItems()
        collectionView.registerReuseIdentifiers(
            CellReuseIdentifier.profileHeader,
            CellReuseIdentifier.profileCounters,
            CellReuseIdentifier.wallSelector,
        )

        wallViewModel.update {
            self.collectionView.reloadData() // FIXME: reloadData is bad!
        }
    }

    private func computeCellWidth() -> CGFloat {
        // TODO: Account for insets
        return collectionView.bounds.width
    }

    // MARK: UICollectionViewDataSource

    override func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1 // header
             + 1 // wall selector
             + wallViewModel.filteredPosts.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {
        switch section {
        case 0:
            viewModel.displayItems.count
        case 1:
            1
        default:
            wallViewModel.filteredPosts[section - 2].displayItems.count
        }
    }

    private var postCellFactory: FeedCellFactory {
        FeedCellFactory(
            palette: palette,
            environment: environment,
            roundProfilePictures: roundProfilePictures,
            traitCollection: traitCollection,
        )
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

    override func collectionView(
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
                return cell
            }
        case 1:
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
                    .padding(.vertical, 8)
                }
            return cell
        default:
            return postCellFactory.dequeueReusableCell(
                in: self,
                at: indexPath,
                displayItemSelector: { self.postDisplayItem(forIndexPath: $0)! },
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
                postCellFactory.prefetchDisplayItem(postItem) {
                    computeCellWidth()
                }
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
