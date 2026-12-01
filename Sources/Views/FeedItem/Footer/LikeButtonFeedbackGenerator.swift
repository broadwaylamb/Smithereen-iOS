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

@MainActor
private let impactFBG = UIImpactFeedbackGenerator()

@MainActor
private let notificationFBG = UINotificationFeedbackGenerator()

extension View {
    func likeButtonFeedback(liked: Bool) -> some View {
        if #available(iOS 17.0, *) {
            // NOTE: The condition here is inverted because SwiftUI.
            // We want .success when the user likes a post
            // and .impact when the user withdraws their like.
            // Counterintuitive as it is, this condition is correct.
            return sensoryFeedback(liked ? .impact : .success, trigger: liked)
        }
        return onChange(of: liked) { liked in
            if liked {
                notificationFBG.notificationOccurred(.success)
            } else {
                impactFBG.impactOccurred()
            }
        }
    }
}

