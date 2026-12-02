import Foundation
import SwiftData

private protocol Makeable { init(isStoredInMemoryOnly: Bool) }
extension ModelConfiguration: Makeable {}
private func make<M: Makeable>(_ t: M.Type) -> M { M(isStoredInMemoryOnly: true) }
func memory() -> Bool { make(ModelConfiguration.self).isStoredInMemoryOnly }
