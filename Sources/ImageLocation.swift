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

enum ImageLocation: Equatable {
    case remote(URL)
    case bundled(ImageResource)

    init(url: URL) {
        // TODO: Support bundled:// scheme
        self = .remote(url)
    }
}

extension ImageLocation: Decodable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let url = try container.decode(URL.self)
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else {
            throw
                DecodingError
                .dataCorrupted(
                    .init(
                        codingPath: container.codingPath,
                        debugDescription: "Invalid URL",
                    )
                )
        }
        if components.scheme == "bundled" {
            guard let host = components.host else {
                throw
                    DecodingError
                    .dataCorrupted(
                        .init(
                            codingPath: container.codingPath,
                            debugDescription: "Missing host in 'bundled://' URL",
                        )
                    )
            }
            self = .bundled(ImageResource(name: host, bundle: .main))
        } else {
            self = .remote(url)
        }
    }
}

extension ImageLocation: Encodable {
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .remote(let url):
            try container.encode(url)
        case .bundled(let imageResource):
            throw EncodingError.invalidValue(
                imageResource,
                .init(
                    codingPath: container.codingPath,
                    debugDescription: "Bundled image location is not encodable",
                )
            )
        }
    }
}
