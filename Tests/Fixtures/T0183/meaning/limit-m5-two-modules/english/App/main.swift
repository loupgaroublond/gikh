import Foundation
import SwiftData
import Lib

Swift.print(1)
_ = ModelConfiguration("n", isStoredInMemoryOnly: true)
Swift.print(2)
_ = ModelConfiguration.init("n", isStoredInMemoryOnly: true)
Swift.print(3)
let c: ModelConfiguration = .init("n", isStoredInMemoryOnly: true)
Swift.print("done")
