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

enum Constants {
    static let clientID = URL(
        string: Bundle.main.object(
            forInfoDictionaryKey: "SMITHEREEN_CLIENT_ID"
        ) as! String
    )!

    static let appURLScheme: String = {
        let urlTypes = Bundle.main.object(
            forInfoDictionaryKey: "CFBundleURLTypes"
        ) as! [Any]
        let dict = urlTypes.first as! [String : Any]
        let schemes = dict["CFBundleURLSchemes"] as! [String]
        return schemes[0]
    }()

    static let oauthRedirectURL = URL(string: "\(appURLScheme)://oauth-callback")!

    static let appVersion = Bundle
        .main
        .object(forInfoDictionaryKey: "CFBundleShortVersionString") as! String

    static let userAgent = "\(Bundle.main.bundleIdentifier!)/\(appVersion)"

    static let bugReportEmail = Bundle.main
        .object(forInfoDictionaryKey: "SMITHEREEN_BUG_REPORT_EMAIL") as! String

    static let pictureCornerRadius: CGFloat = 2.5
}

extension Permission {
    static let requiredPermissions: [Permission] = [
        .account,
        .newsfeed,
        .notifications,
        .offline,
        .friends(),
        .groups(),
        .likes(),
        .messages(),
        .photos(),
        .wall(),
    ]
}
