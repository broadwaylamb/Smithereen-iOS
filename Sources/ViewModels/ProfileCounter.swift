import SwiftUI

struct ProfileCounter {
    let value: Int
    let text: LocalizedStringKey

    init(value: Int?, text: (Int) -> LocalizedStringKey) {
        self.value = value ?? 0

        // Values above 1000 will use abbreviated notation
        // like 1.2K or 2M.
        // We want to always use the plural form with
        // such values, so we pass 1000 for them for selecting
        // the right localization key.
        self.text = text(min(self.value, 1000))
    }
}
