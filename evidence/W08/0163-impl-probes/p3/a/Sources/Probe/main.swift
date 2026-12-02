import Foundation
import SwiftData

print(1)
_ = ModelConfiguration.make()
print(2)
_ = ModelConfiguration(flag: true)
print("done")
extension ModelConfiguration {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
extension ModelConfiguration {
    static func make() -> Self { Self(isStoredInMemoryOnly: true) }
    init(flag: Bool) { self.init(isStoredInMemoryOnly: flag) }
}
