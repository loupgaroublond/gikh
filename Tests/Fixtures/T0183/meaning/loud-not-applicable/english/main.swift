import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
extension ModelConfiguration {
    init(for kind: Other.Type) { print("own"); self.init(isStoredInMemoryOnly: true) }
}
print(1); _ = ModelConfiguration(for: Item.self)
print(2); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(3); _ = ModelConfiguration.self.init(for: Item.self)
print(4); let k = ModelConfiguration.self; _ = k.init(for: Item.self)
print(5); _ = ModelConfiguration(for: Other.self)
print("done")
