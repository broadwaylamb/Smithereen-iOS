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

