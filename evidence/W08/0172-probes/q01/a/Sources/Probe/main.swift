import Foundation
import SwiftData

print(1)
_ = ModelConfiguration.self.init(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
