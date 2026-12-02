import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
extension ModelContainer {
    convenience init(_ kind: Item.Type) throws {
        print("own")
        try self.init(for: kind, Other.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }
    static func make(for kind: Item.Type) throws -> ModelContainer {
        print("factory")
        return try ModelContainer(for: kind, Other.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }
}
print(1)
_ = try ModelContainer(Item.self)
print(2)
_ = try ModelContainer.make(for: Item.self)
print(3)
_ = try ModelContainer.init(for: Item.self, Other.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
print(4)
_ = try SwiftData.ModelContainer(for: Item.self, Other.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
print("done")
