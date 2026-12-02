import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
extension MemoryMakeable where Self == ModelConfiguration {
    init(for kind: Item.Type, note: String = "") {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
extension ModelConfiguration: MemoryMakeable {}
print(1)
_ = ModelConfiguration(for: Item.self)
print("done")
