// Compiles; the wrapper is not disfavored, so the Yiddish call and every English `Button(t) { }` now take the
// wrapper instead of SwiftUI's initializer (README: this is the resolution change D-0057 forbids).
import SwiftUI
typealias קנעפּל = Button
extension Button where Label == Text {
    init<S: StringProtocol>(_ title: S, פּעולה action: @escaping @MainActor () -> Void) { self.init(title, action: action) }
}
struct V: View {
    let t: String
    var body: some View { קנעפּל(t) { } }
}
