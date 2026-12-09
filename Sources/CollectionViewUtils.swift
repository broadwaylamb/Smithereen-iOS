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

struct CellReuseIdentifier<T>: RawRepresentable {
    typealias Cell = T
    var rawValue: String
}

extension UICollectionView {
    func registerReuseIdentifiers<each Cell: UICollectionViewCell>(
        _ ids: repeat CellReuseIdentifier<each Cell>
    ) {
        for id in repeat each ids {
            register(type(of: id).Cell.self, forCellWithReuseIdentifier: id.rawValue)
        }
    }

    func registerSupplementaryView<each View: UICollectionReusableView>(
        ofKind kinds: repeat (CollectionViewDecorationKind<each View>, CellReuseIdentifier<each View>)
    ) {
        for (kind, reuseIdentifier) in repeat each kinds {
            register(
                type(of: kind).View.self,
                forSupplementaryViewOfKind: kind.rawValue,
                withReuseIdentifier: reuseIdentifier.rawValue,
            )
        }
    }

    func dequeueReusableCell<Cell: UICollectionViewCell>(
        withReuseIdentifier reuseIdentifier: CellReuseIdentifier<Cell>,
        for indexPath: IndexPath,
    ) -> Cell {
        dequeueReusableCell(
            withReuseIdentifier: reuseIdentifier.rawValue,
            for: indexPath
        ) as! Cell
    }

    func dequeueReusableSupplementaryView<View: UICollectionReusableView>(
        ofKind kind: CollectionViewDecorationKind<View>,
        withReuseIdentifier reuseIdentifier: CellReuseIdentifier<View>,
        for indexPath: IndexPath,
    ) -> View {
        dequeueReusableSupplementaryView(
            ofKind: kind.rawValue,
            withReuseIdentifier: reuseIdentifier.rawValue,
            for: indexPath,
        ) as! View
    }
}

struct CollectionViewDecorationKind<T: UIView>: RawRepresentable {
    typealias View = T
    var rawValue: String
}

extension UICollectionViewLayout {
    func registerDecorationView<each View: UICollectionReusableView>(
        ofKind kinds: repeat CollectionViewDecorationKind<each View>
    ) {
        for kind in repeat each kinds {
            register(type(of: kind).View.self, forDecorationViewOfKind: kind.rawValue)
        }
    }
}

extension NSCollectionLayoutDecorationItem {
    static func background<View: UICollectionReusableView>(
        elementKind: CollectionViewDecorationKind<View>
    ) -> Self {
        background(elementKind: elementKind.rawValue)
    }
}

typealias CellRegistration<Item> =
    UICollectionView.CellRegistration<UICollectionViewCell, Item>

extension CellRegistration {
    @MainActor
    init(configurationProvider: @escaping @MainActor (IndexPath, Item) -> UIContentConfiguration) {
        self.init(handler: { cell, indexPath, item in
            MainActor.assumeIsolated {
                cell.contentConfiguration = configurationProvider(indexPath, item)
            }
        })
    }
}

extension UICollectionViewCompositionalLayout {
    convenience init<SectionIdentifier: Hashable & Sendable, ItemIdentifier: Hashable & Sendable>(
        dataSource: Lateinit<UICollectionViewDiffableDataSource<SectionIdentifier, ItemIdentifier>>,
        sectionProvider: @escaping (SectionIdentifier, Int, NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection,
    ) {
        self.init { sectionIndex, layoutEnvironment in
            sectionProvider(
                dataSource.wrappedValue.sectionIdentifier(for: sectionIndex)!,
                sectionIndex,
                layoutEnvironment,
            )
        }
    }
}

extension UICollectionLayoutListConfiguration {
    mutating func itemSeparators<SectionIdentifier: Hashable & Sendable, ItemIdentifier: Hashable & Sendable>(
        _ dataSource: Lateinit<UICollectionViewDiffableDataSource<SectionIdentifier, ItemIdentifier>>,
        _ handler: @escaping (ItemIdentifier, IndexPath, inout UIListSeparatorConfiguration) -> Void
    ) {
        itemSeparatorHandler = { indexPath, configuration in
            var configuration = configuration
            let dataSource = dataSource.wrappedValue
            let itemIdentifier = MainActor.assumeIsolated {
                dataSource.itemIdentifier(for: indexPath)!
            }
            handler(itemIdentifier, indexPath, &configuration)
            return configuration
        }
    }
}
