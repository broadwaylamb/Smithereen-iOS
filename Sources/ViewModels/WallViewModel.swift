import SmithereenAPI
import SwiftUI

@MainActor
final class WallViewModel: ObservableObject {
    let api: any APIService
    let db: SmithereenDatabase
    let ownerID: ActorID?
    let errorObserver: ErrorObserver

    @Published private var posts: [PostViewModel] = []

    @Published var wallMode: User.WallMode {
        didSet {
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
        let viewModels = await PostViewModel.create(
            api: api,
            db: db,
            posts: wall.items,
            profiles: wall.profiles,
        )

        await MainActor.run {
            withAnimation(.easeIn) {
                posts = viewModels
            }
        }
    }

    func update(completion: (() -> Void)? = nil) {
        Task {
            await errorObserver.runCatching {
                try await self.doUpdate()
            }
            completion?()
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
