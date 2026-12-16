// Wrapper and call in one module: also ambiguous.
import SwiftUI
typealias קנעפּל = Button
extension Button where Label == Text {
    @_disfavoredOverload
    init<S: StringProtocol>(_ title: S, פּעולה action: @escaping @MainActor () -> Void) { self.init(title, action: action) }
}
struct V: View {
    let t: String
    var body: some View { קנעפּל(t) { } }
}
