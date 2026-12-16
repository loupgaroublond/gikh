import Foundation
import SwiftData

print(1)
let kind = ModelConfiguration.self
_ = kind.init(isStoredInMemoryOnly: true)
print(2)
typealias Setup = ModelConfiguration
_ = Setup(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
