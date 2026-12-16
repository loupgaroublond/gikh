import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
protocol Mk { init(isStoredInMemoryOnly: Bool) }
extension ModelConfiguration: Mk {}
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Int) { print("own"); self.init(isStoredInMemoryOnly: isStoredInMemoryOnly != 0) }
}
func make<M: Mk>(_ kind: M.Type) -> M { M(isStoredInMemoryOnly: true) }
print(1); _ = make(ModelConfiguration.self)
print(2); _ = ModelConfiguration(isStoredInMemoryOnly: 1)
print(3); _ = ModelConfiguration(isStoredInMemoryOnly: true)
print(4); let c: ModelConfiguration = .init(isStoredInMemoryOnly: 1); _ = c
print(5); let d: ModelConfiguration = .init(isStoredInMemoryOnly: true); _ = d
print("done")
