import Foundation
import SwiftUI

enum Style: String, CaseIterable {
    case plain = "p"
    case loud = "l"
}

struct Tag {
    var name: String
}

struct Book {
    var title: String
    var pageCount: Int
    var tags: [Tag]
}

struct Panel {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.layoutDirection) var layoutDirection
}

@MainActor func tilted() -> some View {
    Text("a").environment(\.layoutDirection, .rightToLeft)
}
