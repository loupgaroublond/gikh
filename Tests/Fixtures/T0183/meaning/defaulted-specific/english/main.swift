import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
extension ModelContainer {
    convenience init(for kind: Item.Type, note: String = "") throws {
        print("own")
        try self.init(for: Schema([kind]), configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }
}
print(1)
_ = try ModelContainer(for: Item.self)
print("done")
