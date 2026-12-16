// Module `Lib`, as the generated wrapper library is: a Yiddish name for Button, and a wrapper of the
// generic String-title initializer, which SwiftUI itself marks @_disfavoredOverload. The wrapper gives the
// closure the Yiddish label פּעולה. D-0061 item 2 makes it @_disfavoredOverload too, because an English
// trailing-closure call `Button(t) { }` fits it as well as the original (the closure needs no label).
import SwiftUI
public typealias קנעפּל = Button
extension Button where Label == Text {
    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, פּעולה action: @escaping @MainActor () -> Void) {
        self.init(title, action: action)
    }
}
