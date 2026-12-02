import Foundation
import SwiftData

@Model final class Item { var n: Int = 0; init() {} }
protocol Mk { init(for kind: Item.Type) }
struct Box: Mk { init(for kind: Item.Type) { print("own") } }
func build<ModelConfiguration: Mk>(_ t: ModelConfiguration.Type) -> ModelConfiguration { ModelConfiguration(for: Item.self) }
print(1)
_ = build(Box.self)
print("done")
