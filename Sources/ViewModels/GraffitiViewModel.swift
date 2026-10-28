import SwiftUI
import SmithereenAPI
import MediaGridLayout

@MainActor
final class GraffitiViewModel: ObservableObject, Identifiable, @MainActor HasAspectRatio {
    var graffiti: Graffiti
    let asyncImageViewModel: AsyncImageViewModel

    init(graffiti: Graffiti) {
        self.graffiti = graffiti
        self.asyncImageViewModel = AsyncImageViewModel(
            sizes: graffiti.imageSizes,
        )
    }

    var aspectRatio: Double {
        graffiti.imageSizes.aspectRatio
    }
}
