import Foundation
import SwiftData
import Lib

let s = Schema([])
Swift.print(1)
_ = ModelConfiguration(schema: s)
Swift.print(2)
_ = ModelConfiguration.init(schema: s)
Swift.print(3)
let c: ModelConfiguration = .init(schema: s)
Swift.print("done")
