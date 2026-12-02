import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
extension ModelConfiguration {
    static func ModelConfiguration(for kind: Item.Type) -> SwiftData.ModelConfiguration {
        print("own")
        return SwiftData.ModelConfiguration(isStoredInMemoryOnly: true)
    }
    static func viaName() -> SwiftData.ModelConfiguration { ModelConfiguration(for: Item.self) }
}
print(1)
_ = ModelConfiguration.viaName()
print(2)
_ = ModelConfiguration(for: Item.self)
print("done")
