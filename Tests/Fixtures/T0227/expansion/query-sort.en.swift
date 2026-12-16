import SwiftUI
import SwiftData
@Model final class Item { var name: String = ""; init() {} }
struct V: View {
    @Query(sort: \Item.name) private var sorted: [Item]
    var body: some View { Text("\(sorted.count)") }
}
