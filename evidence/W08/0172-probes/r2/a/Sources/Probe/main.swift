import Foundation
struct Box { var n = 0 }
extension Box { init(for n: Int, version: Int = 1) { self.n = n + version } }
extension Date { init(for n: Int) { print("own", n); self.init() } }
print(1)
_ = Date(for: 5)
let b: Box = .init(for: 3)
print(b.n, Box(for: 1, version: 2).n)
print("done")
