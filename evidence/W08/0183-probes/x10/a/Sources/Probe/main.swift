import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
struct Wrap<T> { var v: T? = nil; init() {} }
extension Wrap where T == Int { init(for n: Int) { print("wrap"); self.init(); v = n } }
extension Optional<ModelConfiguration> { init(for kind: Item.Type) { print("opt"); self = .some(ModelConfiguration(isStoredInMemoryOnly: true)) } }
extension Array where Element == ModelConfiguration { init(for kind: Item.Type) { print("arr"); self.init(); append(ModelConfiguration(for: kind)) } }
print(1); _ = Wrap<Int>(for: 1)
print(2); let w: Wrap<Int> = .init(for: 2); _ = w
print(3); let o: ModelConfiguration? = .init(for: Item.self); _ = o
print(4); _ = Optional<ModelConfiguration>(for: Item.self)
print(5); _ = [ModelConfiguration](for: Item.self)
print(6); let a: [ModelConfiguration] = .init(for: Item.self); print(a.count)
print("done")
