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
import SwiftUIIntrospect

struct SettingsView: View {
    let api: any AuthenticationService
    let db: SmithereenDatabase
    @EnvironmentObject private var paletteHolder: PaletteHolder
    @AppStorage(.roundProfilePictures) private var roundProfilePictures: Bool
    @EnvironmentObject private var errorObserver: ErrorObserver

    private func eraseCache() async {
        // TODO: Spinner?
        await errorObserver.runCatching {
            try await db.erase()
            URLCache.smithereenMediaCache.removeAllCachedResponses()
        }
    }

    var body: some View {
        List {
            Section {
                AreYouSureButton(
                    title: "Erase cache",
                    confirmationTitle: "Erase",
                    confirmationRole: .destructive,
                ) {
                    Task {
                        await eraseCache()
                    }
                }
            } header: {
                Text("Cache", comment: "Section title in settings")
            } footer: {
                Text(
                    """
                    All Smithereen data cached on this device will be deleted.
                    """,
                    comment: "Explainer section footer in settings"
                )
            }
            Section(header: Text("Appearance")) {
                Toggle("Round profile pictures", isOn: $roundProfilePictures)
                MenuPicker("Color theme", selection: $paletteHolder.palette) {
                    ForEach(Palette.allCases) { palette in
                        Text(verbatim: palette.name)
                            .tag(palette)
                    }
                }
            }
            Section {
                AreYouSureButton(
                    title: "Sign out",
                    confirmationTitle: "Sign out",
                    role: .destructive,
                    confirmationRole: .destructive
                ) {
                    Task {
                        await eraseCache()
                        await api.logOut()
                    }
                }
            }
        }
        .tint(nil)
        .listStyle(.grouped)
        .colorScheme(.light)
    }
}

private struct AreYouSureButton: View {
    var title: LocalizedStringKey
    var confirmationTitle: LocalizedStringKey
    var role: ButtonRole?
    var confirmationRole: ButtonRole?
    var action: () -> Void

    @State private var confirmationPresented: Bool = false

    var body: some View {
        Button(title, role: role) {
            confirmationPresented = true
        }
        .tint(.black)
        .frame(maxWidth: .infinity, alignment: .center)
        .confirmationDialog(
            "Are you sure?",
            isPresented: $confirmationPresented,
            titleVisibility: .visible,
        ) {
            Button(confirmationTitle, role: confirmationRole, action: action)
        }
        .colorScheme(.light)
    }
}

#Preview("Settings") {
    SettingsView(api: MockApi(), db: try! .createInMemory())
        .environmentObject(PaletteHolder())
}
