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

    func dequeueReusableCell<Cell: UICollectionViewCell>(
        withReuseIdentifier reuseIdentifier: CellReuseIdentifier<Cell>,
        for indexPath: IndexPath,
    ) -> Cell {
        dequeueReusableCell(
            withReuseIdentifier: reuseIdentifier.rawValue,
            for: indexPath
        ) as! Cell
    }
}

struct CollectionViewDecorationKind<View: UIView>: RawRepresentable {
    var rawValue: String
}

extension UICollectionViewLayout {
    func registerDecorationView<View: UICollectionReusableView>(
        ofKind kind: CollectionViewDecorationKind<View>
    ) {
        register(View.self, forDecorationViewOfKind: kind.rawValue)
    }
}

extension NSCollectionLayoutDecorationItem {
    static func background<View: UICollectionReusableView>(
        elementKind: CollectionViewDecorationKind<View>
    ) -> Self {
        background(elementKind: elementKind.rawValue)
    }
}

