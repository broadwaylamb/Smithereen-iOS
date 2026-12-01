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

struct CompactPostFooterView: View {
    @ObservedObject var viewModel: PostViewModel

    @EnvironmentObject private var errorObserver: ErrorObserver
    @State private var composeRepostIsShown = false

    var body: some View {
        HStack(spacing: 8) {
            if viewModel.displayCommentButton {
                CompactPostFooterButton(
                    alignment: .firstTextBaseline,
                    image:
                        Image(.commentFilled)
                        .resizable()
                        .frame(width: 15, height: 14)
                        .alignmentGuide(.firstTextBaseline) { $0.height - 3.5 },
                    count: viewModel.commentCount,
                    highlighted: false,
                    action: { /* TODO */ },
                )
            }
            Spacer()
            if viewModel.displayRepostButton {
                CompactPostFooterButton(
                    alignment: .center,
                    image:
                        Image(.repostFilled)
                        .resizable()
                        .frame(width: 15, height: 14),
                    count: viewModel.repostCount,
                    highlighted: viewModel.reposted,
                    action: {
                        composeRepostIsShown = true
                    },
                )
                .disabled(!viewModel.canRepost)
            }
            if viewModel.displayLikeButton {
                CompactPostFooterButton(
                    alignment: .center,
                    image: Image(.likeFilled)
                        .resizable()
                        .frame(width: 15, height: 13),
                    count: viewModel.likeCount,
                    highlighted: viewModel.liked,
                    action: viewModel.like,
                )
                .likeButtonFeedback(liked: viewModel.liked)
                .disabled(!viewModel.canLike)
            }
        }
        .font(.caption)
        .sheet(isPresented: $composeRepostIsShown) {
            ComposePostView.forRepost(
                isShown: $composeRepostIsShown,
                errorObserver: errorObserver,
                repostedPostViewModel: viewModel,
            )
        }
    }
}

private struct CompactPostFooterButton<Image: View>: View {
    var alignment: VerticalAlignment
    var image: Image
    var count: Int
    var highlighted: Bool
    var action: @MainActor () -> Void

    @EnvironmentObject private var palette: PaletteHolder

    var body: some View {
        Button(action: action) {
            HStack(alignment: alignment, spacing: 6) {
                image
                if count != 0 {
                    Text(
                        "\(count)",
                        comment: "The number of comments/likes/reposts of a post"
                    )
                    .fontWeight(.bold)
                    .contentTransitionIfAvailable(.numericText(value: Double(count)))
                }
            }
        }
        .padding(0)
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 4))
        .tint(
            highlighted
                ? palette.compactPostButtonHighlightedTint : palette.compactPostButtonTint
        )
        .frame(minWidth: 40, minHeight: 26, maxHeight: 26)
    }
}
