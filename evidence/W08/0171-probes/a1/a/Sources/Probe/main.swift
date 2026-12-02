import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = Setup(isStoredInMemoryOnly: true)
print(3)
_ = ModelConfiguration.init(isStoredInMemoryOnly: true)
print(4)
_ = Setup.make()
print("done")
typealias Setup = ModelConfiguration
extension Setup {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
    static func make() -> Self { Self(isStoredInMemoryOnly: true) }
}
