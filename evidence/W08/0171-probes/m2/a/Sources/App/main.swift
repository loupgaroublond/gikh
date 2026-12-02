import Foundation
import SwiftData
import Lib

Swift.print(1)
_ = ModelConfiguration(isStoredInMemoryOnly: 1)
Swift.print(2)
_ = ModelConfiguration.init(isStoredInMemoryOnly: 1)
Swift.print(3)
let c: ModelConfiguration = .init(isStoredInMemoryOnly: 1)
Swift.print("done")
