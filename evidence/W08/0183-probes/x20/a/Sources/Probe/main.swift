import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
extension ModelConfiguration { init(for kind: Item.Type?, extra: Int = 0) { print("own"); self.init(isStoredInMemoryOnly: true) } }
print(1); _ = ModelConfiguration(for: Item.self)
print(2); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(3); let d: ModelConfiguration = .init(for: Item.self, extra: 1); _ = d
print("done")
