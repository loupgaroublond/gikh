import Foundation
import SwiftData

struct Mine { init(isStoredInMemoryOnly: Bool) { print("mine") } }
print(1)
let m = Mine(isStoredInMemoryOnly: true)
let c: ModelConfiguration = .init(isStoredInMemoryOnly: true)
print("done")
