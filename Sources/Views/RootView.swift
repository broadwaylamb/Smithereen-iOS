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

struct RootView: View {
    let api: any AuthenticationService & APIService
    let db: SmithereenDatabase

    @StateObject var viewModel: RootViewModel

    init(
        api: any AuthenticationService & APIService,
        db: SmithereenDatabase,
    ) {
        self.api = api
        self.db = db
        self._viewModel = StateObject(wrappedValue: RootViewModel(api: api, db: db))
    }

    @StateObject private var errorObserver = ErrorObserver()

    @ScaledMetric(relativeTo: .body)
    private var profilePictureSize = 37

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @ViewBuilder
    private func profilePictureView() -> some View {
        if let sizes = viewModel.profilePictureSizes {
            UserProfilePictureView(sizes: sizes)
        } else {
            Color.clear
        }
    }

    var body: some View {
        SMSlideableMenuView {
            SMSideMenuItem(value: .profile) {
                UserProfileView(
                    userID: nil,
                    api: api,
                    db: db,
                    errorObserver: errorObserver
                )
                .commonNavigationDestinations(
                    api: api,
                    db: db,
                    errorObserver: errorObserver
                )
            } label: {
                Label {
                    Text(verbatim: viewModel.profileRowTitle)
                } icon: {
                    profilePictureView()
                        .frame(width: profilePictureSize, height: profilePictureSize)
                }
            }

            SMSideMenuItem("Friends", icon: .friends, value: .friends) {
                FriendsView(db: db)
                    .navigationTitle("Friends")
                    .commonNavigationDestinations(
                        api: api,
                        db: db,
                        errorObserver: errorObserver
                    )
            }

            SMSideMenuItem("News", icon: .news, value: .news) {
                FeedView(viewModel: viewModel.feedViewModel)
                    .navigationTitle("News")
                    .commonNavigationDestinations(
                        api: api,
                        db: db,
                        errorObserver: errorObserver
                    )
            }

            SMSideMenuItem(
                "Settings",
                icon: .settings,
                value: .settings,
                isModal: horizontalSizeClass == .regular,
            ) {
                SettingsView(api: api, db: db)
                    .navigationTitle("Settings")
            }

#if DEBUG
            SMSideMenuItem(
                value: .development,
                isModal: horizontalSizeClass == .regular,
            ) {
                DevelopmentView(api: api)
                    .navigationTitle("Development")
            } label: {
                Label {
                    Text("Development")
                } icon: {
                    Color.clear
                }
            }
#endif
        }
        .task {
            await errorObserver.runCatching {
                try await viewModel.load()
            }
        }
        .environmentObject(errorObserver)
        .alert(errorObserver)
    }
}

extension View {
    func commonNavigationDestinations(
        api: APIService,
        db: SmithereenDatabase,
        errorObserver: ErrorObserver,
    ) -> some View {
        navigationDestinationPolyfill(for: UserProfileNavigationItem.self) { item in
            UserProfileView(
                userID: item.userID,
                api: api,
                db: db,
                errorObserver: errorObserver,
            )
        }
    }
}

#Preview {
    let api = MockApi()
    RootView(
        api: api,
        db: try! .createInMemory(),
    )
    .environmentObject(PaletteHolder())
    .prefireIgnored()
}
