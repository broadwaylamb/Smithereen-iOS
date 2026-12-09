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
import SwiftUI
import SmithereenAPI
import Hammond

struct AnyLocalizedError: LocalizedError {
    let error: Error
    var errorDescription: String? {
        error.localizedDescription
    }
}

extension OAuth.AuthorizationCodeError: @retroactive LocalizedError {
    public var errorDescription: String? {
        let description: String.LocalizationValue
        switch self {
        case .stateMismatch:
            description = "Could not authenticate because of state mismatch."
        case .invalidURL:
            description = "Invalid redirection URL."
        case .rejected:
            description = "Login attempt rejected"
        }
        return String(localized: description)
    }
}

extension Optional where Wrapped: OptionSet, Wrapped.Element == Wrapped {
    mutating func insert(_ newValue: Wrapped) {
        var existing = self ?? []
        existing.insert(newValue)
        self = .some(existing)
    }
}

extension URLResponse {
    var statusCode: HTTPStatusCode {
        HTTPStatusCode(rawValue: (self as! HTTPURLResponse).statusCode)
    }
}

extension CGSize {
    var aspectRatio: CGFloat {
        width / height
    }
}

extension String {
    /// Helps to avoid strings from previews appearing in the localization string catalog.
    var excludedFromLocalization: LocalizedStringKey {
        LocalizedStringKey(stringLiteral: self)
    }
}

extension Error {
    var isCancellationError: Bool {
        if self is CancellationError { return true }
        let nsError = self as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return true
        }
        return false
    }
}

extension String {
    var isBlank: Bool {
        isEmpty || allSatisfy { $0.isWhitespace }
    }
}

extension User {
    var nameComponents: PersonNameComponents {
        PersonNameComponents(
            givenName: firstName,
            middleName: nickname,
            familyName: lastName,
        )
    }
}

extension Birthday {
    var dateComponents: DateComponents {
        DateComponents(
            calendar: Calendar(identifier: .gregorian),
            year: year,
            month: month,
            day: day,
        )
    }
}

extension Data {
    // TODO: Use base64URLAlphabet when it becomes available
    // https://forums.swift.org/t/pitch-adding-base64-urlencoding-and-omitting-padding-options-to-base64-encoding-and-decoding/77659
    func base64EncodedURLString() -> String {
        let encoded = base64EncodedString()
        let characters: [Character] = encoded.map {
            switch $0 {
            case "+": return "-" 
            case "/": return "_"
            default: return $0
            }
        }
        return String(characters)
    }
}

extension Locale {
    static let posix = Locale(identifier: "en_US_POSIX")
}

extension Sequence where Element: Hashable {
    func distinct() -> [Element] {
        var result = [Element]()
        var seen = Set<Element>()
        for element in self {
            if seen.insert(element).inserted {
                result.append(element)
            }
        }
        return result
    }
}

extension WallPost {
    var postForInteractions: WallPost {
        if isMastodonStyleRepost == true {
            return repostHistory?.first ?? self
        } else {
            return self
        }
    }

    var authorIDs: [UserID] {
        var r = [UserID]()
        r.reserveCapacity(1 + (repostHistory?.count ?? 0))
        if let userID = fromID.userID {
            r.append(userID)
        }
        for repost in repostHistory ?? [] {
            if let userID = repost.fromID.userID {
                r.append(userID)
            }
        }
        return r.distinct()
    }
}

extension User {
    var squareProfilePictureSizes: ImageSizes {
        var sizes = ImageSizes()
        sizes.append(size: 50, url: photo50)
        sizes.append(size: 100, url: photo100)
        sizes.append(size: 200, url: photo200)
        sizes.append(size: 400, url: photo400)
        sizes.append(size: .infinity, url: photoMax)
        return sizes
    }

    var fullProfilePictureSizes: ImageSizes {
        var sizes = ImageSizes()
        sizes.append(size: 200, url: photo200Orig)
        sizes.append(size: 400, url: photo400Orig)
        return sizes
    }
}

func assertBackgroundThread(file: StaticString = #file, line: UInt = #line) {
    assert(
        !Thread.isMainThread,
        "This function must run on a background thread!",
        file: file,
        line: line,
    )
}

@propertyWrapper
final class Lateinit<T> {
    private var _value: T?

    var wrappedValue: T {
        get {
            if let _value {
                return _value
            }
            fatalError("Accessing uninitialized value of \(self)")
        }
        set {
            _value = newValue
        }
    }
}
