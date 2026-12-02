import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
class Base { typealias Setup = ModelConfiguration }
final class Derived: Base {}
extension Derived.Setup {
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
