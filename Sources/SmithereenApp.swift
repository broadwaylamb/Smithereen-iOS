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

@main
struct SmithereenApp: App {
    @StateObject private var api = RealAPIService()

    @StateObject private var paletteHolder = PaletteHolder()

    @ViewBuilder
    private var window: some View {
        switch api.state {
        case .loading:
            Color.white.ignoresSafeArea() // TODO: Show LaunchScreen
        case .authenticated(let db):
            RootView(api: api, db: db)
                .captchaPrompt($api.captchaPrompt)
                .openLinks()
        case .notAuthenticated:
            AuthView(viewModel: AuthViewModel(api: api))
        }
    }

    private struct AnimatableAuthenticationState: Equatable {
        var state: AuthenticationState

        static func == (lhs: Self, rhs: Self) -> Bool {
            switch (lhs.state, rhs.state) {
            case (.loading, .loading): return true
            case (.authenticated, .authenticated): return true
            case (.notAuthenticated, .notAuthenticated): return true
            default: return false
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            window
                .animation(
                    .easeIn(duration: 0.15),
                    value: AnimatableAuthenticationState(state: api.state)
                )
                .provideWebAuthenticationSession()
                .provideWindow()
                .tint(paletteHolder.accent)
                .environmentObject(paletteHolder)
                .task {
                    await api.loadAuthenticationState()
                }
        }
    }
}
