import ביבליאָטעק
import SwiftData
@Model final class Item { var name: String = ""; init() {} }
struct V: View {
    @״אָנפֿרעג private var all: [Item]
    var body: some View { Text("\(all.count)") }
}
