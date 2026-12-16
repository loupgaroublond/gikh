// Task 0107: the trailing-closure call, with a String variable as the title, spelled with the Yiddish type name
// (the same call in English is `Button(t) { }`).
import SwiftUI
import Lib

struct V: View {
    let t: String
    var body: some View { קנעפּל(t) { } }
}
