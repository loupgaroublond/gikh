import Foundation
import SwiftData
import Lib

print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: true)
print(2)
_ = ModelConfiguration.init(isStoredInMemoryOnly: true)
print(3)
let c: ModelConfiguration = .init(isStoredInMemoryOnly: true)
print("done")
