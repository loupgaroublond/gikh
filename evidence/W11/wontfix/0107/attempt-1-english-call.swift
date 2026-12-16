// The English spelling of the same call: with Lib imported it is ambiguous too, so the wrapper changes how an
// existing English call resolves (what D-0057 forbids).
import SwiftUI
import Lib
struct V: View {
    let t: String
    var body: some View { Button(t) { } }
}
