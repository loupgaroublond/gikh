import SwiftData
@Model final class Item {
    @Attribute(.unique) var name: String = ""
    var tags: [String] = []
    init() {}
}
