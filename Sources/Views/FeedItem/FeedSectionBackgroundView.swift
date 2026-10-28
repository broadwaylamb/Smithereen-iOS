import SwiftUI
import Combine

final class FeedSectionBackgroundView: UICollectionReusableView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        layer.shadowColor = #colorLiteral(red: 0.8445754647, green: 0.8591627479, blue: 0.8676676154, alpha: 1)
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowRadius = 0
        traitCollectionDidChange(nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.horizontalSizeClass == .regular {
            layer.cornerRadius = 4
            layer.shadowOpacity = 1
        } else {
            layer.cornerRadius = 0
            layer.shadowOpacity = 0
        }
    }
}

extension CollectionViewDecorationKind<FeedSectionBackgroundView> {
    static let feedSectionBackgroundView = Self(rawValue: "feedSectionBackgroundView")
}
