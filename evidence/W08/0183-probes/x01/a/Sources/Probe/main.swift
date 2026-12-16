import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
extension ModelConfiguration {
    init<T>(for kind: T) { print("own"); self.init(isStoredInMemoryOnly: true) }
}
print(1); _ = ModelConfiguration(for: Item.self)
print(2); _ = ModelConfiguration.init(for: Item.self)
print(3); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(4); _ = ModelConfiguration.self.init(for: Item.self)
print(5); let k = ModelConfiguration.self; _ = k.init(for: Item.self)
print(6); _ = ModelConfiguration(for: 7)
print("done")
