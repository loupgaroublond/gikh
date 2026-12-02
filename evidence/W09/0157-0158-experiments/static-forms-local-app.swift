import SwiftUI
import Lib
func t2() -> some View { Text("x").foregroundStyle(.h2t) }
func t8(_ d: Date) -> String { d.formatted(.i5) }
func t9(_ d: String) throws -> Date { try Date(d, strategy: .i5) }
func tA(_ d: Date) -> String { d.formatted(.i6) }
