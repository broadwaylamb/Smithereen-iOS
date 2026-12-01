import SwiftUI
import SmithereenAPI

@MainActor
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

final class ComposePostViewModel: ObservableObject {
    private let errorObserver: ErrorObserver
    private let api: any APIService
    private let wallOwner: ActorID?
    private let repostedPost: PostViewModel?

    @Published var text: String = ""
    @Binding var isShown: Bool

    init(
        errorObserver: ErrorObserver,
        api: any APIService,
        wallOwner: ActorID?,
        isShown: Binding<Bool>,
        repostedPost: PostViewModel? = nil,
    ) {
        self.errorObserver = errorObserver
        self.api = api
        self.wallOwner = wallOwner
        self.repostedPost = repostedPost
        self._isShown = isShown
    }

    var showPlaceholder: Bool {
        text.isEmpty
    }

    var canSubmit: Bool {
        !text.isBlank || repostedPost != nil
    }

    private func done(repostResult: RepostWithCounters? = nil) {
        isShown = false
        if let repostedPost, let repostResult {
            repostedPost.reposted = true
            repostedPost.repostCount = repostResult.repostsCount
            repostedPost.likeCount = repostResult.likesCount
        }
    }

    func submit() {
        Task {
            await errorObserver.runCatching {
                if let repostedPost {
                    let result = try await api.invokeMethod(
                        Execute.repostWithCounters(
                            postID: repostedPost.id,
                            message: text,
                            textFormat: .plain,
                            attachments: nil, // TODO: Support attachments
                            contentWarning: nil, // TODO: Support content warnings
                            guid: nil // FIXME: Pass GUID
                        )
                    )
                    await done(repostResult: result)
                } else {
                    _ = try await api.invokeMethod(
                        Wall.Post(
                            ownerID: wallOwner,
                            message: text,
                            textFormat: .plain,
                            attachments: nil, // TODO: Support attachments
                            contentWarning: nil, // TODO: Support content warnings
                            guid: nil, // FIXME: Pass GUID
                        )
                    )
                    await done()
                }
            }
        }
    }
}
