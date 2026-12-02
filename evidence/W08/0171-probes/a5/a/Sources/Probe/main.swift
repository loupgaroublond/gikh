import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = Box.Setup(isStoredInMemoryOnly: true)
print("done")
enum Box { typealias Setup = ModelConfiguration }
extension Box.Setup {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
