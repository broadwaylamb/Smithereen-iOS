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

extension URLCache {
    static let smithereenMediaCache: URLCache = URLCache(
        memoryCapacity: 20 * 1024 * 1024, // 20 megabytes
        diskCapacity: 512 * 1024 * 1024, // 512 megabytes
    )
}

extension URLSession {
    static let cacheableMediaURLSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = .smithereenMediaCache
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: configuration)
    }()
}
