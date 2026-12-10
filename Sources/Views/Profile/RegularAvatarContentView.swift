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

import UIKit
import Combine

final class RegularAvatarContentView: UIView, @MainActor ContentView {
    struct Configuration: UIContentConfiguration {
        var viewModel: UserProfileViewModel
        var palette: PaletteHolder

        func makeContentView() -> any UIView & UIContentView {
            RegularAvatarContentView(configuration: self)
        }
        
        func updated(for state: any UIConfigurationState) -> Self {
            self
        }
    }

    var configuration: Configuration {
        didSet {
            configurationDidChange()
        }
    }

    private let button = UIButton()

    private var imageSubscription: AnyCancellable?
    private var paletteSubscription: AnyCancellable?

    init(configuration: Configuration) {
        self.configuration = configuration
        super.init(frame: .zero)
        isOpaque = false
        addSubview(button)
        button.layer.cornerRadius = FeedSectionBackgroundView.cornerRadius
        button.imageView?.layer.cornerRadius = FeedSectionBackgroundView.cornerRadius
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configurationDidChange() {
        let vm = configuration.viewModel.regularAvatar
        imageSubscription = vm
            .$phase
            .sink { [weak self] phase in
                guard let self, self.configuration.viewModel.regularAvatar === vm else {
                    return
                }
                self.button.replaceImageWithAnimation(phase.image)
                self.setNeedsLayout()
            }
        button.replaceImageWithAnimation(vm.currentImage)

        button.setImage(configuration.viewModel.regularAvatar.currentImage, for: .normal)
        paletteSubscription = configuration.palette.$palette
            .sink { [weak self] palette in
                self?.paletteDidUpdate(palette)
            }
        self.setNeedsLayout()
    }

    private func paletteDidUpdate(_ palette: Palette) {
        button.backgroundColor = palette.$loadingImagePlaceholder.uiColor
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        button.frame = bounds
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        button.sizeThatFits(size)
    }
}
