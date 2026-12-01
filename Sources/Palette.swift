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

struct Palette {
    var name: String
    @RGBAColor var accent: Color
    @RGBAColor var feedBackground: Color
    @RGBAColor var loadingImagePlaceholder: Color

    @RGBAColor var postFooterSeparator: Color
    @RGBAColor var compactPostButtonTint: Color
    @RGBAColor var compactPostButtonHighlightedTint: Color
    @RGBAColor var regularPostCommentButton: Color
    @RGBAColor var regularPostLikeAndRepostButton: Color
    @RGBAColor var regularPostLikeText: Color

    @RGBAColor var repostVerticalLine: Color
    @RGBAColor var repostIcon: Color

    @RGBAColor var postCodeBlockBackground: Color

    @RGBAColor var grayText: Color
    @RGBAColor var profileCounterNumber: Color

    struct SideMenuPalette: Hashable {
        @RGBAColor var background: Color
        @RGBAColor var selectedBackground: Color
        @RGBAColor var icon: Color
        @RGBAColor var separator: Color
        @RGBAColor var text: Color
    }

    var sideMenu: SideMenuPalette

    static let vk: Palette = .init(
        name: "VK",
        accent: #colorLiteral(red: 0.3432503939, green: 0.5199017525, blue: 0.7226997614, alpha: 1),
        feedBackground: #colorLiteral(red: 0.9191012979, green: 0.9336467385, blue: 0.9507810473, alpha: 1),
        loadingImagePlaceholder: #colorLiteral(red: 0.9420066476, green: 0.9368781447, blue: 0.9587077498, alpha: 1),
        postFooterSeparator: #colorLiteral(red: 0.7706074119, green: 0.8046882749, blue: 0.8388215899, alpha: 1),
        compactPostButtonTint: #colorLiteral(red: 0.6374332905, green: 0.6473867297, blue: 0.6686993241, alpha: 1),
        compactPostButtonHighlightedTint: #colorLiteral(red: 0.3381240964, green: 0.5885308981, blue: 0.8735457659, alpha: 1),
        regularPostCommentButton: #colorLiteral(red: 0.5574500561, green: 0.5769813657, blue: 0.5896793604, alpha: 1),
        regularPostLikeAndRepostButton: #colorLiteral(red: 0.2966219783, green: 0.5122557282, blue: 0.7484264374, alpha: 1),
        regularPostLikeText: #colorLiteral(red: 0.4756277204, green: 0.6297383308, blue: 0.8118918538, alpha: 1),
        repostVerticalLine: #colorLiteral(red: 0.8352941176, green: 0.8470588235, blue: 0.8549019608, alpha: 1),
        repostIcon: #colorLiteral(red: 0.5768606067, green: 0.6835266352, blue: 0.7990577817, alpha: 1),
        postCodeBlockBackground: #colorLiteral(red: 0.9348388314, green: 0.9348388314, blue: 0.9348388314, alpha: 1),
        grayText: #colorLiteral(red: 0.6431373358, green: 0.6431372762, blue: 0.6431372762, alpha: 1),
        profileCounterNumber: #colorLiteral(red: 0.2470588088, green: 0.2470588088, blue: 0.2470588088, alpha: 1),
        sideMenu: .init(
            background: #colorLiteral(red: 0.2235294118, green: 0.2705882353, blue: 0.3215686275, alpha: 1),
            selectedBackground: #colorLiteral(red: 0.1882352941, green: 0.2235294118, blue: 0.2705882353, alpha: 1),
            icon: #colorLiteral(red: 0.6705882353, green: 0.7098039216, blue: 0.7607843137, alpha: 1),
            separator: #colorLiteral(red: 0.2862745098, green: 0.3294117647, blue: 0.3843137255, alpha: 1),
            text: #colorLiteral(red: 0.9058823529, green: 0.9176470588, blue: 0.9450980392, alpha: 1),
        ),
    )

    static let smithereen: Palette = Palette.vk.mapColors(name: "Smithereen") {
        $0.h += 211
        $0.c *= 1.5
    }

    func mapColors(name: String, _ transform: (inout LCHColor) -> Void) -> Palette {
        func map(_ color: RGBAColor) -> RGBAColor {
            var lch = color.toLCH()
            transform(&lch)
            return lch.toRGB()
        }
        return .init(
            name: name,
            accent: map($accent),
            feedBackground: map($feedBackground),
            loadingImagePlaceholder: map($loadingImagePlaceholder),
            postFooterSeparator: map($postFooterSeparator),
            compactPostButtonTint: map($compactPostButtonTint),
            compactPostButtonHighlightedTint: map($compactPostButtonHighlightedTint),
            regularPostCommentButton: map($regularPostCommentButton),
            regularPostLikeAndRepostButton: map($regularPostLikeAndRepostButton),
            regularPostLikeText: map($regularPostLikeText),
            repostVerticalLine: map($repostVerticalLine),
            repostIcon: map($repostIcon),
            postCodeBlockBackground: map($postCodeBlockBackground),
            grayText: map($grayText),
            profileCounterNumber: map($profileCounterNumber),
            sideMenu: .init(
                background: map(sideMenu.$background),
                selectedBackground: map(sideMenu.$selectedBackground),
                icon: map(sideMenu.$icon),
                separator: map(sideMenu.$separator),
                text: map(sideMenu.$text)
            ),
        )
    }
}

extension Palette: Equatable {
    static func == (lhs: Palette, rhs: Palette) -> Bool {
        lhs.name == rhs.name
    }
}

extension Palette: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(name)
    }
}

@dynamicMemberLookup
final class PaletteHolder: ObservableObject {
    private let userDefaults: UserDefaults

    private static let userDefaultsKey = Bundle.main.bundleIdentifier! + ".palette"

    @Published var palette: Palette = .smithereen {
        didSet {
            userDefaults.set(palette.name, forKey: Self.userDefaultsKey)
        }
    }

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        if let paletteName = userDefaults.value(forKey: Self.userDefaultsKey) as? String,
           let preferredPalette = Palette(rawValue: paletteName)
        {
            self.palette = preferredPalette
        }
    }

    subscript<T>(dynamicMember keyPath: KeyPath<Palette, T>) -> T {
        palette[keyPath: keyPath]
    }
}

extension Palette: Identifiable {
    var id: String {
        name
    }
}

extension Palette: RawRepresentable {
    var rawValue: String {
        name
    }

    init?(rawValue: String) {
        guard let palette = Palette.allCases.first(where: { $0.name == rawValue }) else {
            return nil
        }
        self = palette
    }
}

extension Palette: CaseIterable {
    static let allCases: [Palette] = [.smithereen, .vk]
}
