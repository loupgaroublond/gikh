import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol Makeable {}
struct Box: Makeable { init() {} }
extension Makeable where Self == Box {
    init(for kind: Item.Type) {
        print("own")
        self.init()
    }
}
extension ModelConfiguration: Makeable {}
print(1)
_ = Box(for: Item.self)
print(2)
_ = ModelConfiguration(for: Item.self)
print("done")
