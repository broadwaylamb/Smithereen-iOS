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
import SwiftUIIntrospect
import UIKit

extension View {
    func listSectionSpacingPolyfill(_ spacing: CGFloat) -> some View {
        if #available(iOS 17.0, *) {
            return listSectionSpacing(spacing)
        }
        return introspect(.list, on: .iOS(.v15)) { tableView in
            tableView.sectionHeaderHeight = spacing / 2
            tableView.sectionFooterHeight = spacing / 2
        }
        .introspect(.list, on: .iOS(.v16)) { collectionView in
            guard
                let layout = collectionView.collectionViewLayout
                    as? UICollectionViewCompositionalLayout
            else { return }
            collectionView.collectionViewLayout =
                UICollectionViewCompositionalLayout(
                    sectionProvider: { i, layoutEnvironment in
                        let section = layout.sectionProvider(i, layoutEnvironment)

                        if let section {
                            section.contentInsets.bottom = 0
                            if i > 0 {
                                section.contentInsets.top = spacing
                            }
                        }

                        return section
                    },
                    configuration: layout.configuration,
                )
        }
    }
}

extension UICollectionViewCompositionalLayout {
    private typealias SectionProvider =
        @convention(block)
            (Int, any NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection?

    fileprivate var sectionProvider: UICollectionViewCompositionalLayoutSectionProvider {
        // Using a private API here, but this code is only ever invoked on iOS 16 which
        // is quite old. Nothing will break here.
        return unsafeBitCast(
            value(forKey: "_layoutSectionProvider") as AnyObject?,
            to: SectionProvider.self,
        )
    }
}
