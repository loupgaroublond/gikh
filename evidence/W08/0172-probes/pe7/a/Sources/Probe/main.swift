import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol Makeable { init() }
extension Makeable {
    init(for kind: Item.Type) {
        print("own")
        self.init()
    }
}
struct Box: Makeable {}
print(1)
_ = Box(for: Item.self)
print(2)
let b: Box = .init(for: Item.self)
print(3)
_ = ModelConfiguration(for: Item.self)
print("done")
