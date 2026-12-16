// A typealias of the attribute's type does not make the name a macro: the declaration of the macro is what matters, and
// a typealias does not carry one (E17 of the W07 design report).
import SwiftData
typealias ״אַטריבוט = Schema.Attribute
@Model final class Item { @״אַטריבוט(.unique) var code: Int = 0; init() {} }
