import SwiftUI
import SwiftData
@Model final class Item { var name: String = ""; init() {} }
struct V: View {
    @Query private var all: [Item]
    var body: some View { Text("\(all.count)") }
}
