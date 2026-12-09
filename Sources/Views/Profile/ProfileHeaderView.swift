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

struct UserProfileHeaderView: View {
    var profilePicture: AsyncImageViewModel
    var fullName: String
    var onlineOrLastSeen: LocalizedStringKey?
    var ageAndPlace: LocalizedStringKey?

    var body: some View {
        GenericProfileHeaderView(
            profilePicture: profilePicture,
            title: fullName,
            subheading: onlineOrLastSeen,
            additionalInfo: ageAndPlace,
        ) { profilePictureView, headerInfoView in
            profilePictureView
            headerInfoView
        }
    }
}

struct GroupProfileHeaderView: View {
    var profilePicture: AsyncImageViewModel
    var name: String
    var groupKind: LocalizedStringKey
    var place: LocalizedStringKey?

    var body: some View {
        GenericProfileHeaderView(
            profilePicture: profilePicture,
            title: name,
            subheading: groupKind,
            additionalInfo: place,
        ) { profilePictureView, headerInfoView in
            headerInfoView
            profilePictureView
        }
    }
}

private struct GenericProfileHeaderView<Content: View>: View {
    var profilePicture: AsyncImageViewModel
    var title: String
    var subheading: LocalizedStringKey?
    var additionalInfo: LocalizedStringKey?

    @ViewBuilder
    var content: (ProfilePictureView, ProfileHeaderInfoView) -> Content

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            content(
                ProfilePictureView(profilePicture: profilePicture),
                ProfileHeaderInfoView(
                    title: title,
                    subheading: subheading,
                    additionalInfo: additionalInfo,
                )
            )
        }
        .padding(EdgeInsets(top: 10, leading: 7, bottom: 14, trailing: 7))
    }
}

private let profilePictureHeight: CGFloat = 85

private struct ProfilePictureView: View {
    var profilePicture: AsyncImageViewModel

    var body: some View {
        UserProfilePictureView(viewModel: profilePicture)
            .frame(width: profilePictureHeight, height: profilePictureHeight)
            .aspectRatio(1, contentMode: .fit)
    }
}

private struct ProfileHeaderInfoView: View {
    var title: String
    var subheading: LocalizedStringKey?
    var additionalInfo: LocalizedStringKey?

    @EnvironmentObject private var palette: PaletteHolder

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title)
                .font(.title3)
                .fontWeight(.medium)
            if let subheading {
                Text(subheading)
                    .font(.callout)
                    .foregroundStyle(palette.grayText)
            }
            if let additionalInfo {
                Text(additionalInfo)
                    .font(.callout)
                    .foregroundStyle(palette.grayText)
                    .padding(.top)
            }
        }
        .alignmentGuide(VerticalAlignment.center) { d in
            // While the view fits the profile picture height, center-align it.
            // When it's too tall, use top alignment.
            let trueCenter = d[VerticalAlignment.center]
            return d.height < profilePictureHeight
                ? trueCenter
                : profilePictureHeight / 2
        }
        Spacer(minLength: 0)
        Button {
            /* TODO: Show profile information */
        } label: {
            Image(systemName: "info.circle")
        }
        .accessibilityLabel(
            Text("Information", comment: "User/group profile info button label")
        )
        .buttonStyle(.borderless)
    }
}

@available(iOS 17.0, *)
#Preview("User profile header", traits: .sizeThatFitsLayout) {
    let viewModel = AsyncImageViewModel() // TODO: Use picture
    UserProfileHeaderView(
        profilePicture: viewModel,
        fullName: "Boromir",
        onlineOrLastSeen: "last seen 5 minutes ago".excludedFromLocalization,
        ageAndPlace: "40 years, Gondor".excludedFromLocalization,
    )
    .environmentObject(PaletteHolder())
}

@available(iOS 17.0, *)
#Preview("User profile header with very long name", traits: .fixedLayout(width: 320, height: 640)) {
    let viewModel = AsyncImageViewModel() // TODO: Use picture
    UserProfileHeaderView(
        profilePicture: viewModel,
        fullName: "Grzegorz Brzęczyszczykiewicz",
        onlineOrLastSeen: "online",
        ageAndPlace: "27 years, Chrząszczyżewoszyce powiat Łękołody".excludedFromLocalization,
    )
    .environmentObject(PaletteHolder())
}

@available(iOS 17.0, *)
#Preview("Group profile header", traits: .sizeThatFitsLayout) {
    let viewModel = AsyncImageViewModel() // TODO: Use picture
    GroupProfileHeaderView(
        profilePicture: viewModel,
        name: "Birdwatchers of the Fediverse",
        groupKind: "open group",
        place: "Planet Earth".excludedFromLocalization,
    )
    .environmentObject(PaletteHolder())
}
