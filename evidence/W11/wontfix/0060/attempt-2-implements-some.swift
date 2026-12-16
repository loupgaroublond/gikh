import SwiftUI
typealias אַפּ = App
struct ו: אַפּ {
    @_implements(אַפּ, body)
    var גוף: some Scene { WindowGroup { Text("x") } }
}
