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

protocol APIEntityDatabaseRecord: Codable, PersistableRecord, FetchableRecord {

    /// Leave only the fields that exist as columns in the corresponding database table
    func prepareForDatabase() -> Self
}

extension APIEntityDatabaseRecord {
    public func encode(to container: inout PersistenceContainer) throws {
        try encodeNonNilFields(of: prepareForDatabase(), into: &container)
    }
}

extension User: @retroactive PersistableRecord {}
extension User: @retroactive FetchableRecord {}

extension User: APIEntityDatabaseRecord {
    public enum Columns {
        static let firstName = Column("first_name")
        static let lastName = Column("last_name")
        static let isFriend = Column("is_friend")
    }

    func prepareForDatabase() -> User {
        User(
            id: id,
            firstName: firstName,
            lastName: lastName,
            deactivated: deactivated,
            activityPubID: activityPubID,
            domain: domain,
            status: status,
            url: url,
            nickname: nickname,
            maidenName: maidenName,
            sex: sex,
            birthday: birthday,
            homeTown: homeTown,
            relation: relation,
            relationPartner: relationPartner,
            customProfileFields: customProfileFields,
            city: city,
            connections: connections,
            site: site,
            activities: activities,
            interests: interests,
            music: music,
            movies: movies,
            tv: tv,
            books: books,
            games: games,
            quotes: quotes,
            about: about,
            personal: personal,
            lastSeen: lastSeen,
            blocked: blocked,
            blockedByMe: blockedByMe,
            canPost: canPost,
            canSeeAllPosts: canSeeAllPosts,
            canSendFriendRequest: canSendFriendRequest,
            canWritePrivateMessage: canWritePrivateMessage,
            friendStatus: friendStatus,
            isFriend: isFriend,
            isFavorite: isFavorite,
            isHiddenFromFeed: isHiddenFromFeed,
            wallDefault: wallDefault,
            photo50: photo50,
            photo100: photo100,
            photo200: photo200,
            photo400: photo400,
            photoMax: photoMax,
            photo200Orig: photo200Orig,
            photo400Orig: photo400Orig,
            photoMaxOrig: photoMaxOrig,
            photoID: photoID,
            hasPhoto: hasPhoto,
            firstNameGen: firstNameGen,
            counters: counters,
        )
    }
}

extension UserID: @retroactive DatabaseValueConvertible {}

