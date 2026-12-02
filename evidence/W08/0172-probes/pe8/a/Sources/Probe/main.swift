import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
protocol Tagged {}
extension MemoryMakeable where Self: Tagged {
    init(for kind: Item.Type) {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
extension ModelConfiguration: MemoryMakeable, Tagged {}
print(1)
_ = ModelConfiguration(for: Item.self)
print(2)
_ = ModelConfiguration.init(for: Item.self)
print(3)
let c: ModelConfiguration = .init(for: Item.self)
print("done")
