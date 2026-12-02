import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = Second(isStoredInMemoryOnly: true)
print("done")
typealias Setup = SwiftData.ModelConfiguration
typealias Second = Setup
extension Second {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
