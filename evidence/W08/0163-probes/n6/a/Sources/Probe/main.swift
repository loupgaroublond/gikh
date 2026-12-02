import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = Setup(isStoredInMemoryOnly: true)
print("done")
typealias Setup = ModelConfiguration
extension Setup {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
