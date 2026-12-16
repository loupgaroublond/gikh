// Task 0100 (what task 0227 leaves): a library METHOD inside the Yiddish #״פּרעדיקאַט, written with its Yiddish name
// (dictionary 5 / the manifest: localizedStandardContains ⟶ לאָקאַליזירט־סטאַנדאַרט־אַנטהאַלט).
import Foundation
import _יסוד
import PredLib

struct Item { var name: String }

let p = #״פּרעדיקאַט<Item> { $0.name.לאָקאַליזירט־סטאַנדאַרט־אַנטהאַלט("a") }
