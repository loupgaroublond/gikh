import Foundation
import SwiftData

protocol Versioned { init() }
struct Release: Versioned { var v = 0 }
extension Versioned {
    init(version: Int) { self.init() }
}
let s = Schema([], version: Schema.Version(1, 0, 0))
print(Release(version: 2).v, s.entities.count)
