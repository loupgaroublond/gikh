import Foundation
import SwiftData

print(1)
let make = ModelConfiguration.init(isStoredInMemoryOnly:)
_ = make(true)
print(2)
_ = [true].map(ModelConfiguration.init(isStoredInMemoryOnly:))
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
