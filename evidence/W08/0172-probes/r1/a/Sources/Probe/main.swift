import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(named: "x")
print(2)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration {
    init(named name: String) {
        print("own")
        self.init(name, schema: nil, isStoredInMemoryOnly: true)
    }
}
