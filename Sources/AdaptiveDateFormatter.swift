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

final class AdaptiveDateFormatter: Formatter, @unchecked Sendable {
    static let `default` = AdaptiveDateFormatter()

    private static let relativeDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.doesRelativeDateFormatting = true
        formatter.formattingContext = .middleOfSentence
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter
    }()

    override func string(for obj: Any?) -> String? {
        guard let date = obj as? Date else { return nil }
        return string(from: date)
    }

    func string(from date: Date) -> String {
        // Reproduce the logic from
        // https://github.com/grishka/Smithereen/blob/2162656ff07558c766a50cf7366306bc9e836e72/src/main/java/smithereen/lang/Lang.java#L216
        let now = Date()
        let diffInSeconds = date.distance(to: now)
        switch diffInSeconds {
        case -1 ..< 60:
            return String(localized: "just now")
        case 60 ..< 3600, -3600 ..< -1:
            return date.formatted(
                Date.RelativeFormatStyle(
                    presentation: .numeric,
                    unitsStyle: .wide,
                    capitalizationContext: .middleOfSentence,
                )
            )
        case -2*24*60*60 ..< 2*24*60*60:
            return Self.relativeDateFormatter.string(from: date)
        default:
            let calendar = Calendar.autoupdatingCurrent
            let year = calendar.component(.year, from: date)
            let currentYear = calendar.component(.year, from: now)
            let formatStyle = Date.FormatStyle(capitalizationContext: .middleOfSentence)
                .day()
                .month(.wide)
                .hour(.conversationalDefaultDigits(amPM: .abbreviated))
                .minute()
            if year == currentYear {
                return date.formatted(formatStyle)
            } else {
                return date.formatted(formatStyle.year())
            }
        }
    }
}

