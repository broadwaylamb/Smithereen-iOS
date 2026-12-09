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

    enum UpdateKind {
        case post(PostViewModel)
    }

    struct Update {
        var id: Newsfeed.Get.UpdateID
        var kind: UpdateKind

        @MainActor
        var displayItems: [FeedDisplayItem] {
            switch kind {
            case .post(let postViewModel):
                return postViewModel.displayItems
            }
        }
    }

    @Published private(set) var updates: [Update] = []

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

        let newUpdates = response.items.compactMap { update -> Update? in
            let kind: UpdateKind
            switch update.item {
            case .post(let postUpdate):
                // TODO: Respect postUpdate.matchedFilters
                kind = .post(PostViewModel(api: api, db: db, post: postUpdate.post))
            case .photo(_):
                return nil // TODO
            case .photoTag(_):
                return nil // TODO
            case .friend(_):
                return nil // TODO
            case .groupJoin(_):
                return nil // TODO
            case .groupCreate(_):
                return nil // TODO
            case .eventJoin(_):
                return nil // TODO
            case .eventCreate(_):
                return nil // TODO
            case .board(_):
                return nil // TODO
            case .relation(_):
                return nil // TODO
            }
            return Update(id: update.id, kind: kind)
        }

        await MainActor.run {
            for update in newUpdates {
                switch update.kind {
                case .post(let viewModel):
                    viewModel.update(profiles: response.profiles)
                }
            }
            // TODO: Don't replace existing updates, mutate them instead.
            self.updates = newUpdates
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
