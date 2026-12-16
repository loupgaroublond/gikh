// Compiles: a wrapper whose signature is more specialized than the original's (String, not any StringProtocol)
// ranks above it although both are disfavored. It is a different declaration, not a wrapper of the original's
// shape, and a Substring title still reaches only the original (README).
import SwiftUI
typealias קנעפּל = Button
extension Button where Label == Text {
    @_disfavoredOverload
    init(_ title: String, פּעולה action: @escaping @MainActor () -> Void) { self.init(title, action: action) }
}
struct V: View {
    let t: String
    var body: some View { קנעפּל(t) { } }
}
