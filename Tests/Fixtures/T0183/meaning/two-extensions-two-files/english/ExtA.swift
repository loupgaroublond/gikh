import SwiftData
extension ModelConfiguration { init(for kind: Item.Type) { print("ownA"); self.init(isStoredInMemoryOnly: true) } }
