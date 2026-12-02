import Foundation
import SwiftData

protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
extension ModelConfiguration: MemoryMakeable {}
func make<M: MemoryMakeable>(_ kind: M.Type) -> M { kind.init(isStoredInMemoryOnly: true) }
print(1)
_ = make(ModelConfiguration.self)
print("done")
