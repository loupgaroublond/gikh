import Foundation
import SwiftData

print(1)
_ = (ModelConfiguration)(isStoredInMemoryOnly: true)
print(2)
let list = [ModelConfiguration(isStoredInMemoryOnly: true)]
print(list.count)
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
