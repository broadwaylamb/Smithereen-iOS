import SwiftUI
import SmithereenAPI
import MediaGridLayout

@MainActor
final class PhotoViewModel: ObservableObject, Identifiable, @MainActor HasAspectRatio {
    var photo: Photo
    let asyncImageViewModel: AsyncImageViewModel

    init(photo: Photo) {
        self.photo = photo
        self.asyncImageViewModel = AsyncImageViewModel(
            sizes: photo.imageSizes,
            blurHash: photo.blurhash,
        )
    }

    var aspectRatio: Double {
        photo.imageSizes.aspectRatio
    }
}
