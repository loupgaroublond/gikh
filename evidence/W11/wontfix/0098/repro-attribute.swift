// Task 0098 (what task 0227 leaves): SwiftData's member attribute, written with its Yiddish name (dictionary 5:
// `Attribute(_:)` ⟶ ״אַטריבוט) under the English @Model. It COMPILES; the model macro reads the attribute by its NAME.
import SwiftData
import Lib
@Model final class Item { @״אַטריבוט(.unique) var code: Int = 0; init() {} }
