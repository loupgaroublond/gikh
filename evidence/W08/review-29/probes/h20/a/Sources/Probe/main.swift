import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
func local() { struct ModelConfiguration { var n = 0 }; _ = ModelConfiguration() }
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
