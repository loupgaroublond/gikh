// Control: the same predicate with Apple's name inside the Yiddish macro declaration compiles. The macro is not at fault;
// the method's name is.
import Foundation
import PredLib
struct Item { var name: String }
let p = #״פּרעדיקאַט<Item> { $0.name.localizedStandardContains("a") }
