import SwiftUI
import SwiftData
import Observation
import Foundation
import M2
@״באַאָבאַכטבאַר final class Store { var n = 0 }
@״מאָדעל final class Item { @Attribute(.unique) var name: String = ""; var tags: [String] = []; init() {} }
func f() -> ״פּרעדיקאַט<Item> { #״פּרעדיקאַט<Item> { $0.name.contains("a") && !$0.tags.isEmpty } }
struct V: View {
    @״צושטאַנד private var count = 0
    @״אָנפֿרעג private var all: [Item]
    @״אָנפֿרעג(סאָרטירן: \Item.name) private var sorted: [Item]
    var body: some View { Text("\(count) \(all.count) \(sorted.count)") }
}
let s: ״צושטאַנד<Int> = ״צושטאַנד(initialValue: 1)
