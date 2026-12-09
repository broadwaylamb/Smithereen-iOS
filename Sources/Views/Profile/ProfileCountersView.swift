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

import SwiftUI

struct ProfileCountersView: View {
    var counters: [ProfileCounter]

    @EnvironmentObject private var palette: PaletteHolder

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Spacer(minLength: 0)
                ForEach(counters.indexed(), id: \.offset) { (i, counter) in
                    if counter.value > 0 {
                        VStack {
                            Text(verbatim: formatCounter(counter.value))
                                .font(.title2)
                                .fontWeight(.medium)
                                .foregroundStyle(palette.profileCounterNumber)
                                .contentTransitionIfAvailable(
                                    .numericText(value: counter.value)
                                )
                            Text(counter.text)
                                .foregroundStyle(palette.grayText)
                        }
                        .padding(.horizontal, 6)
                    }
                }
                Spacer(minLength: 0).layoutPriority(1)
            }
        }
        .padding(.vertical, 10)
        // Fixing an iOS 16 bug when ScrollView nested inside a refreshable List
        // becomes itself refreshable.
        .environment(\EnvironmentValues.refresh as! WritableKeyPath<_, _>, nil)
    }
}

private func formatCounter(_ n: Int) -> String {
    // We want to use locale-specific decimal separators,
    // but always use the abbreviations from the English locale, like 12K, 3M.
    // For this reason, just using `.number.notation(.compactName)` is not enough,
    // because e.g. for the Russian locale it will produce "12 тыс." instead of "12K".
    //
    // But at the same time we can't hardcode the en_US locale, because it will use
    // the US-specific decimal separator, which we don't want.
    let scale: Double
    let abbreviation: String
    let abs = abs(n)
    let canBeFractional: Bool
    switch abs {
    case 0..<1000:
        scale = 1
        abbreviation = ""
        canBeFractional = false
    case 1000..<1_000_000:
        scale = 0.001
        abbreviation = "K"
        canBeFractional = abs < 10_000
    case 1_000_000..<1_000_000_000:
        scale = 0.000_001
        abbreviation = "M"
        canBeFractional = abs < 10_000_000
    default:
        scale = 0.000_000_001
        abbreviation = "B"
        canBeFractional = abs < 10_000_000_000
    }

    return n.formatted(
        .number
            .scale(scale)
            .precision(.fractionLength(canBeFractional ? 0...1 : 0...0))
    ) + abbreviation
}

@available(iOS 17.0, *)
#Preview(traits: .sizeThatFitsLayout) {
    ProfileCountersView(
        counters: [
            ProfileCounter(value: 2) { "\($0) friends" },
            ProfileCounter(value: 5) { "\($0) in common" },
            ProfileCounter(value: 21) { "\($0) followers" },
            ProfileCounter(value: 1) { "\($0) groups" },
            ProfileCounter(value: 129) { "\($0) photos" },
            ProfileCounter(value: 1) { "\($0) videos" },
            ProfileCounter(value: 1531) { "\($0) audios" },
        ]
    )
    .environmentObject(PaletteHolder())
}
