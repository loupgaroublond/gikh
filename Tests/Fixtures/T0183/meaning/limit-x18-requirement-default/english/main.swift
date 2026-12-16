import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
@Model final class Other { var n: Int = 0; init() {} }
protocol P { init(for kind: Item.Type) }
extension P where Self == ModelConfiguration { init(for kind: Item.Type) { print("default"); self.init(isStoredInMemoryOnly: true) } }
extension ModelConfiguration: P {}
func g<T: P>(_ kind: T.Type) -> T { T(for: Item.self) }
print(1); _ = ModelConfiguration(for: Item.self)
print(2); _ = g(ModelConfiguration.self)
print(3); let c: ModelConfiguration = .init(for: Item.self); _ = c
print(4); let k: any P.Type = ModelConfiguration.self; _ = k.init(for: Item.self)
print("done")
