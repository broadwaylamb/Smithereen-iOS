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

import Combine
import SmithereenAPI
import SwiftUI

@MainActor
final class WallViewModel: ObservableObject {
    let api: any APIService
    let db: SmithereenDatabase
    let ownerID: ActorID?
    let errorObserver: ErrorObserver

    let hasChangesPublisher = PassthroughSubject<Void, Never>()

    @Published private var posts: [PostViewModel] = [] {
        didSet {
            hasChangesPublisher.send()
        }
    }

    @Published var wallMode: User.WallMode {
        didSet {
            hasChangesPublisher.send()
            update()
        }
    }

    init(
        api: any APIService,
        db: SmithereenDatabase,
        ownerID: ActorID?,
        wallMode: User.WallMode,
        errorObserver: ErrorObserver,
    ) {
        self.api = api
        self.db = db
        self.ownerID = ownerID
        self.wallMode = wallMode
        self.errorObserver = errorObserver
    }

    var wallModeSelectorSectionIndex: Int {
        1
    }

    private func doUpdate() async throws {
        let filter: Wall.Get.Filter
        switch wallMode {
        case .owner:
            filter = .owner
        case .all:
            filter = .all
        }
        let wall = try await api.invokeMethod(
            Execute.wallWithProfile(
                ownerID: ownerID,
                offset: nil, // TODO: Pagination
                count: nil, // TODO: Pagination
                filter: filter,
                fields: ActorStorage.actorFields,
            )
        )
        try db.cacheUsers(wall.profiles)
        let viewModels = await createPostViewModels(wall.items)

        await MainActor.run {
            for viewModel in viewModels {
                viewModel.update(profiles: wall.profiles)
            }
            withAnimation(.easeIn) {
                posts = viewModels
            }
        }
    }

    @concurrent
    func createPostViewModels(_ posts: [WallPost]) async -> [PostViewModel] {
        // We must do this off the main thread, this can be expensive
        posts.map { PostViewModel(api: api, db: db, post: $0) }
    }

    func update() {
        Task {
            await errorObserver.runCatching {
                try await self.doUpdate()
            }
        }
    }

    var filteredPosts: [PostViewModel] {
        switch wallMode {
        case .owner:
            return posts.filter {
                $0.post.fromID == ownerID ?? ActorID(db.currentUserID)
            }
        case .all:
            return posts
        }
    }
}
