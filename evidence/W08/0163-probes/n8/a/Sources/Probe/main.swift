import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration where Self: Sendable {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
