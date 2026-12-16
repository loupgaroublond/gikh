// Behaviour of attempt 2: the witness the compiler chose is the Yiddish member.
import SwiftUI
typealias בליק = View
struct ו: בליק {
    @_implements(בליק, Body) typealias גוףטיפּ = Text
    @_implements(בליק, body)
    var גוף: Text { print("גוף ran"); return Text("x") }
}
func viaProtocol<T: View>(_ v: T) -> T.Body { v.body }
print(type(of: viaProtocol(ו())))
