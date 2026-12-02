import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol Mk { init(for forTypes: any PersistentModel.Type..., isStoredInMemoryOnly: Bool) }
extension Mk { static func make() -> Self { Self.init(for: Item.self, isStoredInMemoryOnly: true) } }
extension ModelConfiguration: Mk {}
print(1)
_ = ModelConfiguration.make()
print("done")
