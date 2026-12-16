import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
enum NS {
    protocol Mem { init(isStoredInMemoryOnly: Bool) }
    protocol Stored: Mem {}
}
extension ModelConfiguration: NS.Stored {}
extension NS.Mem {
    init(for kind: Item.Type) {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
print(1)
_ = ModelConfiguration(for: Item.self)
print(2)
_ = ModelConfiguration.init(for: Item.self)
print(3)
let c: ModelConfiguration = .init(for: Item.self)
print("done")
