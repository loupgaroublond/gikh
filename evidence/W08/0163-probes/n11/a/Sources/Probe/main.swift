import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = Cache(isStoredInMemoryOnly: true)
print("done")
struct Cache {}
extension Cache {
    init(isStoredInMemoryOnly: Bool) { print("cache") }
}
