import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
struct Screen { struct ModelConfiguration { var n = 0 } }
extension ModelConfiguration {
    init(for kind: Item.Type) {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
print(1)
_ = SwiftData.ModelConfiguration(for: Item.self)
print(2)
_ = ModelConfiguration(for: Item.self)
print("done")
