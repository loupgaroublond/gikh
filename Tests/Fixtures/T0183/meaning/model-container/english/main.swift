import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
struct Stop: Error {}
extension ModelContainer {
    convenience init(for kind: Item.Type) throws { print("own"); throw Stop() }
    convenience init(for kind: Other.Type, configurations: Int) throws { print("own2"); try self.init(for: Item.self) }
}
print(1); _ = try? ModelContainer(for: Item.self)
print(2); let c: ModelContainer? = try? .init(for: Item.self); _ = c
print(3); _ = try? ModelContainer(for: Other.self, configurations: 1)
print(4); let later = { try ModelContainer(for: Other.self, Item.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)) }; _ = later
print(5); _ = try? ModelContainer.self.init(for: Item.self)
print("done")
