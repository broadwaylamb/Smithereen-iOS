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

struct RegularPostFooterView: View {
    @ObservedObject var viewModel: PostViewModel

    @EnvironmentObject private var palette: PaletteHolder

    @EnvironmentObject private var errorObserver: ErrorObserver
    @State private var composeRepostIsShown = false

    var body: some View {
        HStack(spacing: 0) {
            if viewModel.displayCommentButton {
                Button(action: { /* TODO */ }) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(.commentOutline)
                            .alignmentGuide(.firstTextBaseline) { $0.height - 4 }
                        Text(
                            "\(viewModel.commentCount) comments",
                            comment: """
                        The number of comments of a post. \
                        If the number is 0, should be imperative
                        """,
                        )
                        .contentTransitionIfAvailable(
                            .numericText(value: Double(viewModel.commentCount))
                        )
                    }
                    .padding(.horizontal, 15)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderless)
                .tint(palette.regularPostCommentButton)
            }

            Spacer()

            Group {
                if viewModel.displayRepostButton {
                    Button {
                        composeRepostIsShown = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(viewModel.reposted ? .repostFilled : .repostOutline)
                            if viewModel.repostCount != 0 {
                                Text(
                                    "\(viewModel.repostCount)",
                                    comment: "The number of reposts of a post"
                                )
                                .fontWeight(.semibold)
                                .contentTransitionIfAvailable(
                                    .numericText(value: Double(viewModel.repostCount))
                                )
                            }
                        }
                        .padding(.horizontal, 15)
                        .padding(.vertical, 14)
                    }
                    .disabled(!viewModel.canRepost)
                }

                if viewModel.displayLikeButton {
                    Button(action: viewModel.like) {
                        HStack(spacing: 8) {
                            Text("Like")
                                .tint(palette.regularPostLikeText)
                            Image(viewModel.liked ? .likeFilled : .likeOutline)
                            if viewModel.likeCount != 0 {
                                Text(
                                    "\(viewModel.likeCount)",
                                    comment: "The number of likes of a post"
                                )
                                .fontWeight(.semibold)
                                .contentTransitionIfAvailable(
                                    .numericText(value: Double(viewModel.likeCount))
                                )
                            }
                        }
                        .padding(.horizontal, 15)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderless)
                    .tint(palette.regularPostLikeAndRepostButton)
                    .likeButtonFeedback(liked: viewModel.liked)
                    .disabled(!viewModel.canLike)
                }
            }
            .buttonStyle(.borderless)
            .tint(palette.regularPostLikeAndRepostButton)
        }
        .font(.callout)
        .sheet(isPresented: $composeRepostIsShown) {
            ComposePostView
                .forRepost(
                    isShown: $composeRepostIsShown,
                    errorObserver: errorObserver,
                    repostedPostViewModel: viewModel,
                )
        }
    }
}

