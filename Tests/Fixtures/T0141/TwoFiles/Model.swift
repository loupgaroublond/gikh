// Task 0141 fixture: the declarations. An app's model with everyday names, and one own static
// member of a framework type.
import SwiftUI

struct Recipe {
    var title: String
    var body: String
    var isShared = false
    func caption(for shared: Bool) -> String { shared ? title : body }
}

enum Step {
    case current
    case moved(default: Int)
}

extension Font {
    static var recipe: Font { .system(size: 14) }
}
