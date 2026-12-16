import ביבליאָטעק
import SwiftData
@Model final class Item { var name: String = ""; init() {} }
struct V: View {
    @״אָנפֿרעג(סאָרטירן: \Item.name) private var sorted: [Item]
    var body: some View { Text("\(sorted.count)") }
}
