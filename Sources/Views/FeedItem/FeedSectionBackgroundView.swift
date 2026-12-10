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

final class FeedSectionBackgroundView: UICollectionReusableView {
    static let cornerRadius: CGFloat = 4

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        layer.shadowColor = #colorLiteral(red: 0.8445754647, green: 0.8591627479, blue: 0.8676676154, alpha: 1)
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowRadius = 0
        traitCollectionDidChange(nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.horizontalSizeClass == .regular {
            layer.cornerRadius = Self.cornerRadius
            layer.shadowOpacity = 1
        } else {
            layer.cornerRadius = 0
            layer.shadowOpacity = 0
        }
    }
}

extension CollectionViewDecorationKind<FeedSectionBackgroundView> {
    static let feedSectionBackgroundView = Self(rawValue: "feedSectionBackgroundView")
}
