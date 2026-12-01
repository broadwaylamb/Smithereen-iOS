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

/// Regular `SwiftUI.Text` embedded in a `ScrollView` is REALLY
/// slow for large text amounts, so we use a `UITextView` for that.
struct TechnicalDataTextView: UIViewRepresentable {
    var content: String

    init(_ content: String) {
        self.content = content
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        textView.text = content
    }
}

