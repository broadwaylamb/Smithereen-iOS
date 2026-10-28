import UIKit

extension UIView {
    func sizeThatFits(width: CGFloat) -> CGSize {
        sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
    }
}

extension UIButton {
    func replaceImageWithAnimation(_ newImage: UIImage?) {
        UIView.transition(
            with: self,
            duration: 0.2,
            options: [.curveEaseIn, .transitionCrossDissolve],
            animations: {
                self.setImage(newImage, for: .normal)
            },
        )
    }
}
