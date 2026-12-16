import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
extension ModelConfiguration {
    init(for kinds: Item.Type..., note: String = "") { print("own", kinds.count); self.init(isStoredInMemoryOnly: true) }
}
print(1); _ = ModelConfiguration(for: Item.self, Item.self, note: "y")
print(2); _ = ModelConfiguration(for: Item.self, note: "x")
print("done")
