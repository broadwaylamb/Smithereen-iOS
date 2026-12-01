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
import SmithereenAPI

@MainActor
final class FeedViewModel: ObservableObject {
    private let api: APIService
    private let db: SmithereenDatabase
    private let errorObserver: ErrorObserver

    private static let autoupdateThrottleInterval: TimeInterval = 30

    private var lastUpdated: Date?

    private lazy var autoUpdater = Timer.scheduledTimer(
        withTimeInterval: 5, // Will be throttled though
        repeats: true
    ) { [weak self] _ in
        MainActor.assumeIsolated {
            self?.update(userInitiated: false)
        }
    }

    @Published private(set) var posts: [PostViewModel] = []

    init(api: APIService, db: SmithereenDatabase, errorObserver: ErrorObserver) {
        self.api = api
        self.db = db
        self.errorObserver = errorObserver
        // TODO: Enable auto-updates
//        _ = autoUpdater // trigger lazy initialization
    }

    private nonisolated func doUpdate() async throws {
        let response = try await api.invokeMethod(
            Newsfeed.Get(
                filters: nil, // TODO: Filter
                startFrom: nil, // TODO: Pagination
                count: nil, // TODO: Pagination
                fields: ActorStorage.actorFields,
            )
        )
        try db.cacheUsers(response.profiles)

        // TODO: Don't replace existing posts, mutate them instead.
        let newPosts = response.items.compactMap { update in
            switch update.item {
            case .post(let postUpdate):
                // TODO: Respect postUpdate.matchedFilters
                postUpdate.post
            case .photo(_):
                nil // TODO
            case .photoTag(_):
                nil // TODO
            case .friend(_):
                nil // TODO
            case .groupJoin(_):
                nil // TODO
            case .groupCreate(_):
                nil // TODO
            case .eventJoin(_):
                nil // TODO
            case .eventCreate(_):
                nil // TODO
            case .board(_):
                nil // TODO
            case .relation(_):
                nil // TODO
            }
        }

        let viewModels = await PostViewModel.create(
            api: api,
            db: db,
            posts: newPosts,
            profiles: response.profiles,
        )

        await MainActor.run {
            self.posts = viewModels
        }
    }

    func update(userInitiated: Bool, completion: (@MainActor () -> Void)? = nil) {
        if !userInitiated,
           let lastUpdated,
           lastUpdated.addingTimeInterval(Self.autoupdateThrottleInterval) > Date() {
            // Throttle automatic feed updates
            completion?()
            return
        }
        Task {
            await errorObserver.runCatching {
                try await self.doUpdate()
            }
            lastUpdated = Date()
            completion?()
        }
    }


    func createComposePostViewModel(
        isShown: Binding<Bool>,
    ) -> ComposePostViewModel {
        ComposePostViewModel(
            errorObserver: errorObserver,
            api: api,
            wallOwner: nil,
            isShown: isShown,
        )
    }
}
