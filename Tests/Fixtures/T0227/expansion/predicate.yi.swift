import ביבליאָטעק
import Foundation
@Model final class Item { var name: String = ""; var tags: [String] = []; init() {} }
func f() -> ״פּרעדיקאַט<Item> { #״פּרעדיקאַט<Item> { $0.name.contains("a") && !$0.tags.isEmpty } }
