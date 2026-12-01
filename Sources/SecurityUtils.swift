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

import CryptoKit
import Security
import Foundation
import SmithereenAPI

func secureRandomBytes(count: Int) -> Data {
    var data = Data(count: count)

    var result: OSStatus
    repeat {
        result = data.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) in
            SecRandomCopyBytes(kSecRandomDefault, buffer.count, buffer.baseAddress!)
        }
    } while result != errSecSuccess

    return data
}

extension String {
    func sha256() -> Data {
        var hasher = SHA256()
        var s = self
        s.withUTF8 {
            hasher.update(bufferPointer: UnsafeRawBufferPointer($0))
        }
        return Data(hasher.finalize())
    }
}

struct KeychainAccess {
    let service: String

    struct Error: Swift.Error {
        var status: OSStatus
    }

    private static let encoder = JSONEncoder()
    private static let decoder = JSONDecoder()

    private func accountName(_ session: SessionInfo) -> String {
        var account = "id\(session.userID)@\(session.host)"
        if let port = session.port {
            account += ":\(port)"
        }
        return account
    }

    func storeSession(_ session: SessionInfo) throws {
        let attributes = [
            kSecClass : kSecClassGenericPassword,
            kSecAttrService : service,
            kSecAttrAccount : accountName(session),
            kSecValueData : try Self.encoder.encode(session),
        ] as CFDictionary

        let status = SecItemAdd(attributes, nil)
        if status != errSecSuccess {
            throw Error(status: status)
        }
    }

    func retrieveSession() throws -> SessionInfo? {
        let query = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecMatchLimit: kSecMatchLimitOne,
            kSecReturnData: true,
        ] as CFDictionary

        var result: AnyObject?
        let status = SecItemCopyMatching(query, &result)
        if status == errSecItemNotFound {
            return nil
        }

        if status != errSecSuccess {
            throw Error(status: status)
        }

        guard let data = result as? Data else {
            return nil
        }

        return try Self.decoder.decode(SessionInfo.self, from: data)
    }

    func clear() throws {
        let query = [
            kSecClass : kSecClassGenericPassword,
            kSecAttrService: service,
        ] as CFDictionary

        let status = SecItemDelete(query)
        if status != errSecSuccess && status != errSecItemNotFound {
            throw Error(status: status)
        }
    }
}

extension KeychainAccess.Error: LocalizedError {
    var errorDescription: String? {
        SecCopyErrorMessageString(status, nil) as String?
    }
}
