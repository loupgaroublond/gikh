import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
extension Optional where Wrapped == ModelConfiguration {
    init(for kind: Item.Type) {
        print("own")
        self = .some(ModelConfiguration(isStoredInMemoryOnly: true))
    }
}
print(1)
let c: ModelConfiguration? = .init(for: Item.self)
print(2)
let d = ModelConfiguration?(for: Item.self)
print(3)
let e = Optional<ModelConfiguration>(for: Item.self)
print("done")
