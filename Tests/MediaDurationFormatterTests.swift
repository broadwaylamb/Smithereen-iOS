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

import Testing
import Foundation

@testable import Smithereen

struct MediaDurationFormatterTests {
    @Test(nil, arguments: MediaDurationFormatter.forTesting)
    func zero(formatter: MediaDurationFormatter) {
        #expect(formatter.string(from: 0) == "0:00")
    }

    @Test(nil, arguments: MediaDurationFormatter.forTesting)
    func infinity(formatter: MediaDurationFormatter) {
        #expect(formatter.string(from: .infinity) == nil)
    }

    @Test(nil, arguments: MediaDurationFormatter.forTesting)
    func nan(formatter: MediaDurationFormatter) {
        #expect(formatter.string(from: .nan) == nil)
    }

    @Test(nil, arguments: MediaDurationFormatter.forTesting)
    func lessThanOneHour(formatter: MediaDurationFormatter) {
        #expect(formatter.string(from: 30) == "0:30")
        #expect(formatter.string(from: 125) == "2:05")
        #expect(formatter.string(from: 3599) == "59:59")
    }

    @Test(nil, arguments: MediaDurationFormatter.forTesting)
    func moreThanOneHour(formatter: MediaDurationFormatter) {
        #expect(formatter.string(from: 3600) == "1:00:00")
        #expect(formatter.string(from: 3625) == "1:00:25")
        #expect(formatter.string(from: 3789) == "1:03:09")
        #expect(formatter.string(from: 1000000) == "277:46:40")
    }
}

extension MediaDurationFormatter {
    private static func create(forceLegacyFormatters: Bool) -> MediaDurationFormatter {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .posix
        return MediaDurationFormatter(
            calendar: calendar,
            forceLegacyFormatters: forceLegacyFormatters,
        )
    }

    static let forTesting = [
        create(forceLegacyFormatters: false),
        create(forceLegacyFormatters: true),
    ]
}
