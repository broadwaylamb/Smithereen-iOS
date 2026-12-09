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

struct ContentTransitionPolyfill {
    fileprivate var transition: () -> Any?

    static func numericText(value: Double) -> ContentTransitionPolyfill {
        ContentTransitionPolyfill {
            return if #available(iOS 17.0, *) {
                ContentTransition.numericText(value: value)
            } else {
                nil
            }
        }
    }

    static func numericText(value: Int) -> ContentTransitionPolyfill {
        numericText(value: Double(value))
    }
}

extension View {
    @ViewBuilder
    func contentTransitionIfAvailable(
        _ transition: ContentTransitionPolyfill,
    ) -> some View {
        if #available(iOS 16.0, *), let transition = transition.transition() {
            contentTransition(transition as! ContentTransition)
        } else {
            self
        }
    }
}
