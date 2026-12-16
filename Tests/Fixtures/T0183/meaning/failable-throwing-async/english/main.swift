import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
@Model final class Third { var n: Int = 0; init() {} }
struct Bad: Error {}
extension ModelConfiguration {
    init?(for kind: Item.Type, isStoredInMemoryOnly: Bool) { print("own?"); if !isStoredInMemoryOnly { return nil }; self.init(isStoredInMemoryOnly: true) }
    init(for kind: Other.Type) throws { print("own throws"); throw Bad() }
    init(for kind: Third.Type) async { print("own async"); self.init(isStoredInMemoryOnly: true) }
    init!(for kind: Int) { print("own!"); self.init(isStoredInMemoryOnly: true) }
}
print(1); print(ModelConfiguration(for: Item.self, isStoredInMemoryOnly: false) == nil)
print(2); do { _ = try ModelConfiguration(for: Other.self) } catch { print("caught") }
print(3); _ = await ModelConfiguration(for: Third.self)
print(4); let c: ModelConfiguration? = .init(for: Item.self, isStoredInMemoryOnly: true); print(c != nil)
print(5); let d: ModelConfiguration = .init(for: 1); _ = d
print(6); _ = ModelConfiguration(for: Item.self, Other.self, isStoredInMemoryOnly: true)
print("done")
