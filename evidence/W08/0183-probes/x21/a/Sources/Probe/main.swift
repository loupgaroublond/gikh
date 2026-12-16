import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
extension ModelConfiguration {
    init<S: Sequence>(for kinds: S, isStoredInMemoryOnly: Bool = true) where S.Element == Item.Type { print("own seq"); self.init(isStoredInMemoryOnly: isStoredInMemoryOnly) }
    init(for kind: Item.Type?) { print("own opt"); self.init(isStoredInMemoryOnly: true) }
}
print(1); _ = ModelConfiguration(for: Item.self)
print(2); _ = ModelConfiguration.self.init(for: Item.self)
print(3); _ = (ModelConfiguration)(for: Item.self)
print(4); let k = ModelConfiguration.self; _ = k.init(for: Item.self)
print(5); let c: ModelConfiguration? = .init(for: Item.self); _ = c
print("done")
