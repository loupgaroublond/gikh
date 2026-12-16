import SwiftUI
import SwiftData
import Observation
import Foundation

@Observable final class Store { var n = 0 }
@Model final class Item { @Attribute(.unique) var name: String = ""; var tags: [String] = []; init() {} }
func f() -> Predicate<Item> { #Predicate<Item> { $0.name.contains("a") && !$0.tags.isEmpty } }
struct V: View {
    @State private var count = 0
    @Query private var all: [Item]
    @Query(sort: \Item.name) private var sorted: [Item]
    var body: some View { Text("\(count) \(all.count) \(sorted.count)") }
}
let s: State<Int> = State(initialValue: 1)
