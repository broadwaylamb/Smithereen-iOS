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

import SmithereenAPI

enum ActorStorage {
    static let userFields: [User.Field] = [
        .domain,
        .status,
        .url,
        .nickname,
        .maidenName,
        .sex,
        .birthday,
        .homeTown,
        .relation,
        .customProfileFields,
        .city,
        .connections,
        .site,
        .activities,
        .interests,
        .music,
        .movies,
        .tv,
        .books,
        .games,
        .quotes,
        .about,
        .personal,
        .online,
        .lastSeen,
        .blocked,
        .blockedByMe,
        .canPost,
        .canSeeAllPosts,
        .canSendFriendRequest,
        .canWritePrivateMessage,
        .mutualCount,
        .friendStatus,
        .isFriend,
        .isFavorite,
        .isHiddenFromFeed,
        .followersCount,
        .wallDefault,
        .photo50,
        .photo100,
        .photo200,
        .photo400,
        .photoMax,
        .photo200Orig,
        .photo400Orig,
        .photoMaxOrig,
        .photoID,
        .hasPhoto,
        .firstNameGen,
        .counters,
    ]

    static let groupFields: [Group.Field] = [
    ]

    static let actorFields: [ActorField] =
        (userFields.map(ActorField.init) + groupFields.map(ActorField.init)).distinct()
}
