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

extension URLRequest {
    // Taken from swift-snapshot-testing
    // https://github.com/pointfreeco/swift-snapshot-testing/blob/27b92be8136abe7de7cacede6f32fab43191f3c1/Sources/SnapshotTesting/Snapshotting/URLRequest.swift#L28
    // and slightly adjusted.
    func render() -> String {
        let method = "\(httpMethod ?? "GET") \(url?.absoluteString ?? "(null)")"

        var fields = allHTTPHeaderFields ?? [:]
        if fields["Authorization"] != nil {
            fields["Authorization"] = "Bearer REDACTED"
        }

        let headers = fields
            .map { key, value in "\(key): \(value)" }
            .sorted()

        let body = httpBody.map { ["\n\(String(decoding: $0, as: UTF8.self))"] } ?? []

        return ([method] + headers + body).joined(separator: "\n")
    }
}
