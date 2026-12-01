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

import Foundation
import SmithereenAPI

extension ComparisonResult {
    fileprivate func withOrder(_ order: SortOrder) -> ComparisonResult {
        switch order {
        case .forward:
            return self
        case .reverse:
            switch self {
            case .orderedAscending:
                return .orderedDescending
            case .orderedSame:
                return .orderedSame
            case .orderedDescending:
                return .orderedAscending
            }
        }
    }
}

extension User {
    var nameForSorting: String { lastName ?? firstName }
}

extension String {
    fileprivate var startsWithLetter: Bool {
        first?.isLetter ?? false
    }
}

struct UserNameComparator: SortComparator {
    var order: SortOrder

    func compare(_ lhs: User, _ rhs: User) -> ComparisonResult {
        let lhsName = lhs.nameForSorting
        let rhsName = rhs.nameForSorting
        let lhsStartsWithLetter = lhsName.startsWithLetter
        let rhsStartsWithLetter = rhsName.startsWithLetter
        if lhsStartsWithLetter && !rhsStartsWithLetter {
            return .orderedAscending.withOrder(order)
        }
        if !lhsStartsWithLetter && rhsStartsWithLetter {
            return .orderedDescending.withOrder(order)
        }
        return lhsName.localizedCaseInsensitiveCompare(rhsName).withOrder(order)
    }
}
