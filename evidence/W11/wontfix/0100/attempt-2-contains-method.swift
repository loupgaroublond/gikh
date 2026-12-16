// A second method of the swiftdata example's predicates (`contains`, Yiddish אַנטהאַלט), through a Yiddish wrapper.
import Foundation
import _יסוד
import PredLib
struct Item { var tags: [String] }
let p = #״פּרעדיקאַט<Item> { $0.tags.אַנטהאַלט("a") }
