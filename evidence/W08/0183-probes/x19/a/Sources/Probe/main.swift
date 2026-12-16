import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
struct Box { var n = 0; init(for n: Int) { self.n = n; print("box") } }
extension ModelConfiguration { init(for kind: Item.Type?) { print("own"); self.init(isStoredInMemoryOnly: true) } }
print(1); let b: Box = .init(for: 3); _ = b
print(2); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(3); let d: ModelConfiguration = .init(for: nil); _ = d
print(4); let k = ModelConfiguration.self; _ = k.init(for: Item.self)
print(5); _ = ModelConfiguration.self.init(for: Item.self)
print("done")
