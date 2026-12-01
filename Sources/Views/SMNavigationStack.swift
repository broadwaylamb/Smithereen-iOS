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
import SlideableMenu

struct SMNavigationStack<Content: View>: View {
    var isModal = false
    @ViewBuilder var content: () -> Content

    @State var path = NavigationPath()
    @EnvironmentObject private var palette: PaletteHolder

    @Environment(\.isSlideableMenuFixed) private var isSlideableMenuFixed
    @Environment(\.revealSlideableMenu) private var revealSlideableMenu
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $path) {
            content()
                .navigationBarStyleSmithereen()
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        if !isSlideableMenuFixed && !isModal {
                            Button(action: revealSlideableMenu.callAsFunction) {
                                Image(.menu)
                            }
                            .tint(Color.white)
                        }
                    }
                    .disableLiquidShit()
                    ToolbarItem(placement: .topBarTrailing) {
                        if isModal {
                            Button(action: dismiss.callAsFunction) {
                                Image(.close)
                            }
                            .tint(Color.white)
                        }
                    }
                    .disableLiquidShit()
                }
        }
        .environment(\.pushToNavigationStack) { item in
            path.append(item)
        }
        .navigationBarBackground(palette.accent)
        .navigationBarBackground(.visible)
        .navigationBarColorScheme(.dark)
        .preferredColorScheme(.dark)
        .accentColor(.white)
    }
}

extension EnvironmentValues {
    @Entry var pushToNavigationStack: (any Hashable) -> Void = { _ in }
}

#Preview {
    SMNavigationStack {
        Text("Hello!")
            .navigationTitle("Hello!")
    }
    .environmentObject(PaletteHolder())
}
