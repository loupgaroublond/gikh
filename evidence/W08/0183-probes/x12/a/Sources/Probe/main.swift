import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {}; init(for n: Int, isStoredInMemoryOnly: Bool) { self.n = n + 100 } }
extension Item { convenience init(for n: Int) { print("ext"); self.init(); self.n = n } }
print(Item(for: 1).n)
print(Item.init(for: 2).n)
let i: Item = .init(for: 3); print(i.n)
print(Item(for: 4, isStoredInMemoryOnly: true).n)
print([5].map(Item.init(for:)).map(\.n))
print("done")
