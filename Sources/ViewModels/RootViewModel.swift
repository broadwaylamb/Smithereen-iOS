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
import SmithereenAPI
import SwiftUI

@MainActor
final class RootViewModel: ObservableObject {
    let api: any APIService
    let db: SmithereenDatabase
    let feedViewModel: FeedViewModel
    let errorObserver = ErrorObserver()
    let profilePicture = AsyncImageViewModel()

    @Published private var currentUser: User? {
        willSet {
            if let newValue {
                profilePicture.replaceImage(newValue.squareProfilePictureSizes)
            }
        }
    }

    // periphery:ignore
    private var currentUserObservation: AnyDatabaseCancellable?

    init(api: any APIService, db: SmithereenDatabase) {
        self.api = api
        self.db = db
        self.feedViewModel = FeedViewModel(api: api, db: db, errorObserver: errorObserver)
        currentUser = try? db.getUser(nil)
        let currentUserID = db.currentUserID
        currentUserObservation = db
            .observe(assignOn: self, \.currentUser) { db in
                try User.fetchOne(db, id: currentUserID)
            }
    }

    func load() async throws {
        let request = Users.Get(userIDs: nil, fields: ActorStorage.userFields)
        let user = try await api.invokeMethod(request)
        try db.cacheUsers(user)
    }

    var profileRowTitle: String {
        currentUser?.firstName ?? String(localized: "Profile")
    }
}
