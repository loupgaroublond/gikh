import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
extension ModelContainer {
    convenience init(name: String, for kind: Item.Type) throws {
        print("own", name)
        try self.init(for: Schema([kind]), configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }
}
print(1)
_ = try ModelContainer(name: "x", for: Item.self)
print(2)
_ = try ModelContainer(for: Item.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
print("done")
