// Compiles. Every English name is still written, inside the attribute (see README).
import SwiftUI
typealias אַפּ = App
struct ו: אַפּ {
    @_implements(אַפּ, Body) typealias גוףטיפּ = WindowGroup<Text>
    @_implements(אַפּ, body)
    var גוף: WindowGroup<Text> { WindowGroup { Text("x") } }
}
