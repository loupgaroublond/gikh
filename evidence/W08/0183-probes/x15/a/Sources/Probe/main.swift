import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
actor Counter { var n = 0; init() {} }
extension Counter { init(for n: Int) { self.init(); print("actor") } }
class Base { var n = 0; init() {} }
final class Sub: Base {}
extension Base { @inline(__always) convenience init(for n: Int) { self.init(); self.n = n; print("base") } }
enum Kind { case a, b }
extension Kind { init(for n: Int) { self = n == 0 ? .a : .b; print("enum") } }
@MainActor struct Screen { var n = 0 }
extension Screen { @MainActor init(for n: Int) { self.init(n: n); print("main") } ; nonisolated init(isStoredInMemoryOnly: Bool) { self.init(for: 0, schema: 1); print("nonisolated") }; nonisolated init(for n: Int, schema: Int) { print("plain") } }
extension ModelConfiguration { @MainActor init(for kind: Item.Type) { print("own"); self.init(isStoredInMemoryOnly: true) } }
_ = Counter(for: 1); _ = Base(for: 2); _ = Sub(for: 3); _ = Kind(for: 0)
let k: Kind = .init(for: 1); _ = k
_ = Screen(for: 4); _ = Screen(isStoredInMemoryOnly: true)
_ = ModelConfiguration(for: Item.self)
let c: ModelConfiguration = .init(for: Item.self); _ = c
print("done")
