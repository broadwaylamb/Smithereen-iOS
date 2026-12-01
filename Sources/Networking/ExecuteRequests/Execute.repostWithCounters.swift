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

import Foundation
import SmithereenAPI

struct RepostWithCounters: Codable {
    var postID: WallPostID
    var repostsCount: Int
    var likesCount: Int

    private enum CodingKeys: String, CodingKey {
        case postID = "post_id"
        case repostsCount = "reposts_count"
        case likesCount = "likes_count"
    }
}

extension Execute<Wall.Repost, RepostWithCounters> {
    private static let script = scriptResource("repostWithCounters")

    static func repostWithCounters(
        postID: WallPostID,
        message: String? = nil,
        textFormat: TextFormat? = nil,
        attachments: [AttachmentToCreate]? = nil,
        contentWarning: String? = nil,
        guid: UUID? = nil,
    ) -> Self {
        Execute(
            code: script,
            args: Wall.Repost(
                postID: postID,
                message: message,
                textFormat: textFormat,
                attachments: attachments,
                contentWarning: contentWarning,
                guid: guid,
            )
        )
    }
}
