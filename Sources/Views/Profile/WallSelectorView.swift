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

import Placement
import SwiftUI
import SmithereenAPI

enum WallSelectorActor {
    case me
    case user(firstNameGenitive: String, canSeeAllPosts: Bool)
    case group
}

private struct WallSelectorButton: View {
    var title: LocalizedStringKey
    var mode: User.WallMode
    @Binding var selectedMode: User.WallMode

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.1)) {
                selectedMode = mode
            }
        } label: {
            Text(title)
                .font(.callout)
                .fontWeight(.semibold)
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, horizontalSizeClass == .regular ? 13 : 11)
        .padding(.vertical, horizontalSizeClass == .regular ? 7 : 6)
    }
}

struct WallSelectorView: View {
    var actor: WallSelectorActor
    @Binding var selectedMode: User.WallMode
    @EnvironmentObject private var palette: PaletteHolder
    @Namespace private var animationNamespace
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @ViewBuilder
    private func selectorBackground(mode: User.WallMode) -> some View {
        if selectedMode == mode {
            Color.black
                .opacity(0.12)
                .cornerRadius(3)
                .matchedGeometryEffect(
                    id: "selectorBackground",
                    in: animationNamespace,
                )
        }
    }

    private func button(_ title: LocalizedStringKey, mode: User.WallMode) -> some View {
        WallSelectorButton(title: title, mode: mode, selectedMode: $selectedMode)
            .background {
                selectorBackground(mode: mode)
            }
    }

    private func buttonThatFits(
        longTitle: LocalizedStringKey,
        shortTitle: LocalizedStringKey,
        mode: User.WallMode,
    ) -> some View {
        PlacementThatFits(in: .horizontal, prefersViewThatFits: false) {
            WallSelectorButton(title: longTitle, mode: mode, selectedMode: $selectedMode)
            WallSelectorButton(title: shortTitle, mode: mode, selectedMode: $selectedMode)
        }
        .background {
            selectorBackground(mode: mode)
        }
    }

    private func ownPostsButton(
        firstNameGenitive: String,
        shortTitle: LocalizedStringKey,
    ) -> some View {
        buttonThatFits(
            longTitle: "\(firstNameGenitive)'s posts",
            shortTitle: shortTitle,
            mode: .owner
        )
    }

    var body: some View {
        HStack(spacing: 12) {
            switch actor {
            case .me:
                button("All posts", mode: .all)
                button("My posts", mode: .owner)
            case .user(let firstNameGenitive, canSeeAllPosts: true):
                button("All posts", mode: .all)
                ownPostsButton(
                    firstNameGenitive: firstNameGenitive,
                    shortTitle: "Own posts",
                )
            case .user(let firstNameGenitive, canSeeAllPosts: false):
                ownPostsButton(
                    firstNameGenitive: firstNameGenitive,
                    shortTitle: "All posts",
                )
            case .group:
                button("All posts", mode: .all)
            }
            Spacer(minLength: 0)
        }
        .lineLimit(1)
        .tint(palette.profileCounterNumber)
        .padding(horizontalSizeClass == .regular ? 0 : 7)
    }
}

@available(iOS 17.0, *)
#Preview(traits: .sizeThatFitsLayout) {
    @Previewable @State var mode = User.WallMode.all
    WallSelectorView(
        actor: .user(firstNameGenitive: "Boromir", canSeeAllPosts: true),
        selectedMode: $mode,
    )
    .environmentObject(PaletteHolder())
}
