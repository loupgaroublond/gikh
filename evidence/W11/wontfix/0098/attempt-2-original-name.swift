// Naming the original in the macro's own argument does not help: the model macro looks at the attribute's name.
import SwiftData
import Lib
@Model final class Item { @״אַטריבוט(.unique, originalName: "Attribute") var code: Int = 0; init() {} }
