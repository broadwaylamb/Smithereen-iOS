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
import SafariServices

// Yes, this is the best way to show SFSafariViewController in a SwiftUI app in 2025
// that doesn't break the multi-window scenario on iPad. I know.
private struct OpenLinkModifier: ViewModifier {
    @Environment(\.windowProvider) var windowProvider

    func body(content: Content) -> some View {
        content
            .environment(\.openURL, OpenURLAction { url in
                if url.scheme == "http" || url.scheme == "https" {
                    windowProvider.window
                        .rootViewController?
                        .present(SFSafariViewController(url: url), animated: true)
                    return .handled
                }
                return .systemAction
            })
    }
}

extension View {
    func openLinks() -> some View {
        modifier(OpenLinkModifier())
    }
}
