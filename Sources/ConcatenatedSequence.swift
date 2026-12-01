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

struct ConcatenatedSequence<LHS: Sequence, RHS: Sequence>
    where LHS.Element == RHS.Element
{
    let lhs: LHS
    let rhs: RHS

    init(_ lhs: LHS, _ rhs: RHS) {
        self.lhs = lhs
        self.rhs = rhs
    }
}

extension ConcatenatedSequence: Sequence {
    typealias Element = LHS.Element

    struct Iterator: IteratorProtocol {
        typealias Element = LHS.Element

        fileprivate var lhs: LHS.Iterator
        fileprivate var rhs: RHS.Iterator

        mutating func next() -> LHS.Element? {
            lhs.next() ?? rhs.next()
        }
    }

    func makeIterator() -> Iterator {
        Iterator(lhs: lhs.makeIterator(), rhs: rhs.makeIterator())
    }

    var underestimatedCount: Int {
        lhs.underestimatedCount + rhs.underestimatedCount
    }
}
