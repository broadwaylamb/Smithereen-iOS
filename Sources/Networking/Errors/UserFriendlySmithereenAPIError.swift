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

struct UserFriendlySmithereenAPIError: LocalizedError {
    var error: SmithereenAPIError

    var errorDescription: String? {
        switch error.code {
        case .tooManyRequestsPerSecond:
            String(localized: "Too many requests per second.", table: "ErrorMessages")
        case .floodControl:
            String(
                localized: """
                You are performing the same action too often. Please try again later.
                """,
                table: "ErrorMessages"
            )
        case .accessDenied:
            String(localized: "Access denied.", table: "ErrorMessages")
        default:
            error.message
        }
    }
}
