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

struct PostFooterView: View {
    var viewModel: PostViewModel

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @EnvironmentObject private var palette: PaletteHolder

    var body: some View {
        let metrics = FeedViewMetrics(
            traitCollection: UITraitCollection(
                horizontalSizeClass: UIUserInterfaceSizeClass(horizontalSizeClass)
            )
        )
        if horizontalSizeClass == .regular {
            VStack(spacing: 0) {
                palette.postFooterSeparator
                    .frame(width: .infinity, height: 1)
                    .padding(.leading, metrics.horizontalInset + 3)
                RegularPostFooterView(viewModel: viewModel)
                    .padding(.horizontal, metrics.horizontalInset)
            }
            .padding(.top, 15)
        } else {
            CompactPostFooterView(viewModel: viewModel)
                .padding(.horizontal, metrics.horizontalInset)
                .padding(.top, 13)
                .padding(.bottom, 11)
        }
    }
}
