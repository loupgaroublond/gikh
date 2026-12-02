import Foundation
import SwiftData

print(1)
let c: ModelConfiguration = .init(isStoredInMemoryOnly: true)
print(2)
let d: Setup = .init(isStoredInMemoryOnly: true)
print("done")
typealias Setup = ModelConfiguration
extension Setup {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
