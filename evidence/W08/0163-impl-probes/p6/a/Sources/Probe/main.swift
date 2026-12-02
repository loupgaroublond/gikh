import Foundation
import SwiftData

print(1)
_ = SwiftData.ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = SwiftData.ModelConfiguration.init(isStoredInMemoryOnly: true)
print(3)
print(4)
_ = ModelConfiguration.again()
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
    static func again() -> Self { Self.init(isStoredInMemoryOnly: true) }
}
