import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
print(1); _ = ModelConfiguration(for: Item.self)
print(2); _ = ModelConfiguration(for: Other.self)
print(3); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(4); _ = ModelConfiguration.self.init(for: Other.self)
print(5); _ = ModelConfiguration(for: Item.self, Other.self)
print("done")
