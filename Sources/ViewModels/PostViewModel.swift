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

import GRDB
import SwiftUI
import SmithereenAPI

@MainActor
final class PostViewModel: ObservableObject {
    let api: any APIService
    let db: SmithereenDatabase

    // TODO: Remove this field when https://github.com/swiftlang/swift/issues/83478 is fixed
    private var __post: WallPost
    @Published private(set) var post: WallPost!

    @Published private(set) var commentCount: Int = 0
    @Published var repostCount: Int = 0
    @Published var likeCount: Int = 0
    @Published private(set) var liked: Bool = false
    @Published var reposted = false
    private var authors: LinearDictionaryWithIdentifierKeySelector<[User]> = .init()

    // periphery:ignore
    private var authorsObservation: AnyDatabaseCancellable?

    private(set) var displayItems: [FeedDisplayItem] = []

    typealias ParsedTextCache =
        ArrayBasedDictionary<WallPostID, [RichText.FlattenedBlock]>

    /// This cache is only repopulated whenever the post content changes
    private(set) var parsedTextCache: ParsedTextCache

    nonisolated init(
        api: any APIService,
        db: SmithereenDatabase,
        post: WallPost,
    ) {
        self.api = api
        self.db = db
        self.__post = post
        // TODO: Uncomment when https://github.com/swiftlang/swift/issues/83478 is fixed
//        self._post = Published(wrappedValue: post)
        self.parsedTextCache = Self.parseText(topLevelPost: post)
    }

    /// This function is computationally expensive and must be run off the main thread.
    private static nonisolated func parseText(
        topLevelPost: WallPost,
    ) -> ParsedTextCache {
        assertBackgroundThread()
        return ParsedTextCache(
            topLevelPost.selfAndReposts.compactMap { post in
                guard let text = post.text else { return nil }
                return (post.id, RichText(html: text).flattened())
            }
        )
    }

    private func observeAuthors(_ post: WallPost) {
        authorsObservation = db.observe { db in
            try User.fetchAll(db, ids: post.authorIDs)
        } onChange: { [unowned self] in
            self.setAuthors($0)
        }
    }

    private func setAuthors(_ newAuthors: [User]) {
        authors = .init(newAuthors)
    }

    func update(profiles: [User]) {
        update(from: __post, profiles: profiles, parsedTextCache: parsedTextCache)
    }

    func update(
        from post: WallPost,
        profiles: [User],
        parsedTextCache: ParsedTextCache,
    ) {
        self.post = post
        self.parsedTextCache = parsedTextCache
        commentCount = post.postForInteractions.comments?.count ?? 0
        repostCount = post.postForInteractions.reposts?.count ?? 0
        reposted = post.postForInteractions.reposts?.userReposted ?? false
        likeCount = post.postForInteractions.likes?.count ?? 0
        liked = post.postForInteractions.likes?.userLikes ?? false
        let authorIDs = post.authorIDs
        setAuthors(profiles.filter { authorIDs.contains($0.id) })
        observeAuthors(post)

        displayItems.removeAll()

        func appendSinglePost(_ post: WallPost, kind: PostKind) {
            let author = getAuthor(post.id)
            displayItems.append(
                .header(
                    .init(
                        postViewModel: self,
                        postKind: kind,
                        profilePictureViewModel:
                            AsyncImageViewModel(sizes: author.profilePictureSizes)
                    )
                )
            )
            if let textBlocks = parsedTextCache[post.id] {
                for textBlock in textBlocks {
                    displayItems.append(
                        .textBlock(.init(postKind: kind, block: textBlock))
                    )
                }
            }
            if let mediaGrid = MediaGridViewModel.create(post.attachments) {
                displayItems.append(
                    .mediaGrid(.init(postKind: kind, viewModel: mediaGrid))
                )
            }
            // TODO: Audio
            // TODO: Polls
        }

        appendSinglePost(post, kind: .regular)
        for (level, repost) in (post.repostHistory ?? []).enumerated() {
            appendSinglePost(
                repost,
                kind: .repost(
                    RepostInfo(
                        level: level,
                        isMastodonStyle: level == 0 && isMastodonStyleRepost,
                        repostedPostID: repost.id,
                        entity: .post // TODO: Specify the actual entity
                    )
                )
            )
        }
        if displayCommentButton || displayLikeButton || displayRepostButton {
            displayItems.append(.footer(.init(postViewModel: self)))
        }
    }

    var id: WallPostID {
        post.id
    }

    var originalPostURL: URL {
        post.postForInteractions.url
    }

    var isOwnPost: Bool {
        post.fromID.userID == db.currentUserID
    }

    var canComment: Bool {
        post.postForInteractions.comments?.canComment ?? false
    }

    var displayCommentButton: Bool {
        canComment || (post.postForInteractions.comments?.count ?? 0) > 0
    }

    var canRepost: Bool {
        post.postForInteractions.reposts?.canRepost ?? false
    }

    var displayRepostButton: Bool {
        canRepost || (post.postForInteractions.reposts?.count ?? 0) > 0
    }

    var canLike: Bool {
        post.postForInteractions.likes?.canLike ?? false
    }

    var displayLikeButton: Bool {
        canLike || (post.postForInteractions.likes?.count ?? 0) > 0
    }

    var isMastodonStyleRepost: Bool {
        post.isMastodonStyleRepost ?? false
    }

    /// Returns the author of the post or of one of the reposted posts.
    ///
    /// - parameter id: If this is a repost, the identifier of a reposted post.
    ///   If `nil`, returns the author of the post itself.
    func getAuthor(_ id: WallPostID? = nil) -> PostAuthor {
        let post = getPostIncludingReposted(id)
        guard let authorID = post.fromID.userID else {
            // TODO: Support posts from groups
            fatalError("Posts from groups are not supported")
        }
        if let user = authors[authorID] {
            return user.toPostAuthor()
        }

        // This can only happen if the server doesn't send us the correct array
        // of users in the response.
        fetchAuthorsTask = Task {
            let request = Users.Get(
                userIDs: post.authorIDs,
                fields: ActorStorage.userFields,
            )
            let users = try await api.invokeMethod(request)
            setAuthors(users)
        }

        return PostAuthor(
            id: ActorID(authorID),
            displayedName: "…",
            profilePictureSizes: ImageSizes(),
        )
    }

    private var fetchAuthorsTask: Task<Void, any Error>?

    deinit {
        fetchAuthorsTask?.cancel()
    }

    private func getPostIncludingReposted(_ postID: WallPostID?) -> WallPost {
        guard let postID = postID else {
            return post
        }
        guard let post = post.selfAndReposts[postID] else {
            fatalError("Post with ID \(postID) not found among reposts of \(id)")
        }
        return post
    }

    func getPostDate(postID: WallPostID? = nil) -> String {
        let post = getPostIncludingReposted(postID)
        let formattedDate = AdaptiveDateFormatter.default.string(from: post.date)
        switch post.postSource?.action {
        case .profilePictureUpdate:
            let gender = post.fromID.userID.flatMap { authors[$0] }?.sex
            switch gender {
            case .female:
                return String(localized: "updated her profile picture \(formattedDate)")
            case .male:
                return String(localized: "updated his profile picture \(formattedDate)")
            case .other, nil:
                return String(localized: "updated their profile picture \(formattedDate)")
            }
        case nil:
            return formattedDate
        }
    }

    func like() {
        let previousLikeCount = likeCount
        let previousState = liked
        withLikeAnimation {
            liked.toggle()
            if liked {
                likeCount += 1
            } else {
                likeCount -= 1
            }
        }

        Task {
            do {
                let newLikeCount = if liked {
                    try await api.invokeMethod(Likes.Add(itemID: .post(id))).likes
                } else {
                    try await api.invokeMethod(Likes.Delete(itemID: .post(id))).likes
                }
                if newLikeCount != likeCount {
                    withLikeAnimation {
                        likeCount = newLikeCount
                    }
                }
            } catch {
                // Don't bombard the user with error messages if there was an error,
                // just silently reset to the previous state.
                withLikeAnimation {
                    liked = previousState
                    likeCount = previousLikeCount
                }
            }
        }
    }

    func createComposeRepostViewModel(
        isShown: Binding<Bool>,
        errorObserver: ErrorObserver,
    ) -> ComposePostViewModel {
        ComposePostViewModel(
            errorObserver: errorObserver,
            api: api,
            wallOwner: nil,
            isShown: isShown,
            repostedPost: self,
        )
    }

    private func withLikeAnimation(_ body: () -> Void) {
        withAnimation(.easeInOut(duration: 0.2), body)
    }
}

extension User {
    func toPostAuthor() -> PostAuthor {
        PostAuthor(
            id: ActorID(id),
            displayedName: nameComponents.formatted(.name(style: .medium)),
            profilePictureSizes: squareProfilePictureSizes,
        )
    }
}

extension WallPost {
    var selfAndReposts: LinearDictionaryWithIdentifierKeySelector<some Sequence<WallPost>> {
        .init(ConcatenatedSequence(CollectionOfOne(self), repostHistory ?? []))
    }
}
