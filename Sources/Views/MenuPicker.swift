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

/// A replacement for SwiftUI's Picker, because the latter behaves weirdly in lists on iOS 15
struct MenuPicker<SelectionValue: Hashable, Content: View>: View {
    private var title: LocalizedStringKey
    private var selection: Binding<SelectionValue>
    private var content: () -> Content

    init(
        _ title: LocalizedStringKey,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: @escaping () -> Content,
    ) {
        self.title = title
        self.selection = selection
        self.content = content
    }
    

    var body: some View {
        if #available(iOS 16, *) {
            Picker(title, selection: selection, content: content)
                .pickerStyle(.menu)
        } else {
            HStack {
                Text(title)
                Spacer()
                Picker(selection: selection, content: content, label: { EmptyView() })
                    .pickerStyle(.menu)
            }
            .accessibilityAddTraits(.isButton)
        }
    }
}
