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
import Foundation

extension AttributeScopes {
    struct SmithereenAttributes: AttributeScope {
        struct UserMention: CodableAttributedStringKey {
            typealias Value = UserID
            static let name = "SmithereenUserMention"
        }

        let userMention: UserMention

        let uiKit: UIKitAttributes

        let foundation: FoundationAttributes
    }

    var smithereen: SmithereenAttributes.Type {
        SmithereenAttributes.self
    }
}

extension NSAttributedString.Key {
    static let smithereenUserMention =
        Self(AttributeScopes.SmithereenAttributes.UserMention.name)
}

extension AttributeDynamicLookup {
    subscript<T: AttributedStringKey>(
        dynamicMember keyPath: KeyPath<AttributeScopes.SmithereenAttributes, T>
    ) -> T {
        return self[T.self]
    }
}
