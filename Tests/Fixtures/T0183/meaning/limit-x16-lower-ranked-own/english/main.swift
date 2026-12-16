import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
extension ModelConfiguration {
    init<S: Sequence>(
        for kinds: S, // the kinds
        /* stored */ isStoredInMemoryOnly: Bool = true
    ) where S.Element == Item.Type {
        print("own seq")
        self.init(isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
    init(for kind: Item.Type?) { print("own opt"); self.init(isStoredInMemoryOnly: true) }
    static func line() -> Int {
        let l = 16
        return l
    }
}
print(ModelConfiguration.line())
print(1); _ = ModelConfiguration(for: [Item.self])
print(2); _ = ModelConfiguration(for: Item.self)
print(3); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(4); let d: ModelConfiguration = .init(for: [Item.self], isStoredInMemoryOnly: false); _ = d
print(5); _ = ModelConfiguration(for: nil)
print("done")
