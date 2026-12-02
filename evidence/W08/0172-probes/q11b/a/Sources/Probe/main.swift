import Foundation
import SwiftData

protocol Nameable { init(named: String) }
extension ModelConfiguration: Nameable {}
func make<M: Nameable>(_ kind: M.Type) -> M { kind.init(named: "x") }
print(1)
_ = make(ModelConfiguration.self)
print("done")
extension ModelConfiguration {
    init(named name: String) {
        print("own")
        self.init(name, schema: nil, isStoredInMemoryOnly: true)
    }
}
