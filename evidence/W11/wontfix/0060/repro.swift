// Task 0060: the Yiddish route for App.body (same form as task 0059, with App and Scene).
import SwiftUI

typealias אַפּ = App
typealias זיצונג = Scene
extension App { var גוף: Body { body } }

struct ו: אַפּ {
    var גוף: some זיצונג { WindowGroup { Text("x") } }
}
