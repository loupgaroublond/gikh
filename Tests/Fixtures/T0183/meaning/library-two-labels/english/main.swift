import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(named: "x", isStoredInMemoryOnly: true)
print(2)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration {
    init(named name: String, isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
