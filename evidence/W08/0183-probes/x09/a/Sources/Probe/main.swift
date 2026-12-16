import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
protocol P { init() }
extension P { init(for n: Int) { print("P"); self.init() } }
struct Box: P { init() {}; init(for n: Int) { print("Box") } }
extension ModelConfiguration: P { init() { self.init(isStoredInMemoryOnly: true) } }
func g<T: P>(_ kind: T.Type) -> T { T(for: 1) }
print(1); _ = Box(for: 1)
print(2); _ = g(Box.self)
print(3); _ = ModelConfiguration(for: 1)
print(4); _ = g(ModelConfiguration.self)
print(5); let c: ModelConfiguration = .init(for: 1); _ = c
print(6); _ = ModelConfiguration(for: Item.self)
print("done")
