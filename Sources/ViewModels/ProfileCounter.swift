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

struct ProfileCounter: @unchecked Sendable {
    let value: Int
    let text: LocalizedStringKey

    init(value: Int?, text: (Int) -> LocalizedStringKey) {
        self.value = value ?? 0

        // Values above 1000 will use abbreviated notation
        // like 1.2K or 2M.
        // We want to always use the plural form with
        // such values, so we pass 1000 for them for selecting
        // the right localization key.
        self.text = text(min(self.value, 1000))
    }
}
