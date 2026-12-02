import Foundation
import SwiftData

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
protocol Memoryish {}
extension ModelConfiguration: Memoryish {}
extension Memoryish {
    init(isStoredInMemoryOnly: Bool) {
        print("own")
        self = ModelConfiguration(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly) as! Self
    }
}
