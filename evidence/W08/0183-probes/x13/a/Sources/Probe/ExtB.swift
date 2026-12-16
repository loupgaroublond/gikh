import SwiftData
typealias Setup = ModelConfiguration
extension Setup { init(for kind: Other.Type) { print("ownB"); self.init(for: Item.self) } }
