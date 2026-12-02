import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
extension MemoryMakeable {
    init(for kind: Item.Type) {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
protocol Stored: MemoryMakeable {}
extension ModelConfiguration: Stored {}
print(1)
_ = ModelConfiguration(for: Item.self)
print(2)
_ = ModelConfiguration.init(for: Item.self)
print(3)
let c: ModelConfiguration = .init(for: Item.self)
print("done")
