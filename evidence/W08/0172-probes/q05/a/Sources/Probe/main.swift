import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true) { print("closure") }
print(2)
_ = ModelConfiguration(isStoredInMemoryOnly: 1)
print(3)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool, then: () -> Void) {
        print("own closure")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
        then()
    }
    init(isStoredInMemoryOnly: Int, note: String = "") {
        print("own int")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly != 0)
    }
}
