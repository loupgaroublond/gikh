// Task 0059: the Yiddish route for View.body. A Yiddish name for the protocol (typealias), a Yiddish member
// `גוף` that forwards `body` (a protocol extension, as the library's wrappers do), and a conformer that
// declares only the Yiddish member.
import SwiftUI

typealias בליק = View
extension View { var גוף: Body { body } }

struct ו: בליק {
    var גוף: some בליק { Text("x") }
}
