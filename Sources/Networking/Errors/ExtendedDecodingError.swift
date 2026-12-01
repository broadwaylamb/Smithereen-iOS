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
import Hammond

/// A wrapper for `DecodingError` that also renders
/// the corresponding `URLRequest` and `HTTPURLResponse`.
struct ExtendedDecodingError: TechnicalError, LocalizedError {
    var request: URLRequest
    var response: HTTPURLResponse
    var responseData: Data
    var error: DecodingError

    var errorDescription: String? {
        error.localizedDescription
    }

    private var prettyPrintedResponseData: String {
        do {
            let object = try JSONSerialization
                .jsonObject(with: responseData)
            let prettyPrinted = try JSONSerialization
                .data(withJSONObject: object, options: .prettyPrinted)
            return String(decoding: prettyPrinted, as: UTF8.self)
        } catch {
            return String(decoding: responseData, as: UTF8.self)
        }
    }

    var technicalInfo: String {
        """
        Could not deserialize response for HTTP request:
        \(request.render())
        
        HTTP response:
        \(response.render())
        
        Response data (pretty-printed):
        \(prettyPrintedResponseData)
        
        Error details:
        \(error.technicalInfo)
        """
    }
}


extension HTTPURLResponse {
    fileprivate func render() -> String {
        let status = "Status: \(String(reflecting: statusCode as HTTPStatusCode))"
        let headers = allHeaderFields
            .map { key, value in "\(key): \(value)" }
            .sorted()
        return ([status] + headers).joined(separator: "\n")
    }
}
