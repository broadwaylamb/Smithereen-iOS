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

/// A strongly-typed version of `UIContentView` to avoid casts in implementations
protocol ContentView: UIContentView {
    associatedtype Configuration: UIContentConfiguration

    // periphery:ignore
    var configuration: Configuration { get set }
}

extension ContentView {
    // periphery:ignore
    @_implements(UIContentView, configuration)
    var __contentViewConfiguration: any UIContentConfiguration {
        get {
            configuration
        }
        set {
            configuration = newValue as! Configuration
        }
    }

    func supports(_ configuration: any UIContentConfiguration) -> Bool {
        configuration is Configuration
    }
}
