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
@_spi(Advanced) import SwiftUIIntrospect

struct WindowProvider {
    @Weak var _window: UIWindow?

    init() {
        _window = nil
    }

    init(window: Weak<UIWindow>) {
        __window = window
    }

    var window: UIWindow {
        if let _window {
            return _window
        }
        fatalError("""
            Missing window in window provider. \
            make sure you called `provideWindow()` at the root of the view hierarchy.
            """)
    }
}

private struct WindowProviderModifier: ViewModifier {
    @Weak var window: UIWindow?

    func body(content: Content) -> some View {
        content
            .introspect(.window, on: .iOS(.v15...)) { window in
                self.window = window
            }
            .environment(\.windowProvider, WindowProvider(window: _window))
    }
}

extension EnvironmentValues {
    @Entry var windowProvider: WindowProvider = WindowProvider()
}

extension View {
    func provideWindow() -> some View {
        modifier(WindowProviderModifier())
    }
}
