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
