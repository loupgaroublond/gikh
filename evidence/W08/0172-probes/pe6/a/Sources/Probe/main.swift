import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
extension MemoryMakeable {
    init(named name: String) {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
extension ModelConfiguration: MemoryMakeable {}
print(1)
_ = ModelConfiguration(named: "x")
print(2)
_ = ModelConfiguration(for: Item.self)
print(3)
let c: ModelConfiguration = .init(named: "y")
print("done")
