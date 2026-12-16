import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
struct Box { var n = 0 }
extension Box {
    init(for a: inout Int, isStoredInMemoryOnly b: @autoclosure () -> Bool, _ c: Int = 3, configurations d: @escaping () -> Int = { 4 }, _: String = "", schema: Int = 5) {
        a += 1; self.init(n: a + (b() ? 10 : 0) + c + d() + schema); print("box", n)
    }
}
extension ModelConfiguration {
    init(for a: inout Int, isStoredInMemoryOnly b: @autoclosure () throws -> Bool, _ c: Int = 3, schema: Int = 5) rethrows {
        a += 1; let v = try b(); print("own", a, v, c, schema); self.init(isStoredInMemoryOnly: v)
    }
}
var x = 1
let y = 1
_ = Box(for: &x, isStoredInMemoryOnly: y > 0)
_ = Box(for: &x, isStoredInMemoryOnly: false, 7, configurations: { 8 }, "s", schema: 9)
let b: Box = .init(for: &x, isStoredInMemoryOnly: true); _ = b
_ = ModelConfiguration(for: &x, isStoredInMemoryOnly: y > 0)
_ = ModelConfiguration.init(for: &x, isStoredInMemoryOnly: true, 6, schema: 7)
let c: ModelConfiguration = .init(for: &x, isStoredInMemoryOnly: false); _ = c
print(x, "done")
