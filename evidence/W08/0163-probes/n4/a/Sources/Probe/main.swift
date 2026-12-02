import Foundation
import SwiftData

print(1)
_ = ModelConfiguration.make(isStoredInMemoryOnly: true)
print(2)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
extension ModelConfiguration {
    static func make(isStoredInMemoryOnly: Bool) -> ModelConfiguration {
        print("own")
        return ModelConfiguration(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
