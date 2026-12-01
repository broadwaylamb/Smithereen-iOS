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

extension Execute<Wall.Get.Extended, Wall.Get.Extended.Result> {
    private static let script = scriptResource("wallWithProfile")

    /// Like `Wall.Get` but always returns the wall's owner `User`/`Group` object in the `profiles`/`groups`
    /// array of the result, even if the wall is empty.
    static func wallWithProfile(
        ownerID: ActorID? = nil,
        offset: Int? = nil,
        count: Int? = nil,
        filter: Wall.Get.Filter? = nil,
        fields: [ActorField],
    ) -> Self {
        Execute(
            code: script,
            args: Wall.Get.Extended(
                ownerID: ownerID,
                offset: offset,
                count: count,
                filter: filter,
                fields: fields,
            )
        )
    }
}
