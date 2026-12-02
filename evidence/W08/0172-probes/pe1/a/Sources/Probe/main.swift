import Foundation
import SwiftData

protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
extension MemoryMakeable {
    init(isStoredInMemoryOnly: Int) {
        print("own")
        self.init(isStoredInMemoryOnly: isStoredInMemoryOnly != 0)
    }
}
extension ModelConfiguration: MemoryMakeable {}
print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: 1)
print(2)
_ = ModelConfiguration.init(isStoredInMemoryOnly: 1)
print(3)
let c: ModelConfiguration = .init(isStoredInMemoryOnly: 1)
print(4)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print("done")
