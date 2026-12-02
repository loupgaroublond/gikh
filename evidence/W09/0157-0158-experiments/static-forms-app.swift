import SwiftUI
import Lib
func t0() -> some View { Text("x").foregroundStyle(.red) }
func t1() -> some View { Text("x").foregroundStyle(.h1) }
func t2() -> some View { Text("x").foregroundStyle(.h2) }
func t3() -> some View { Text("x").foregroundStyle(.h3) }
func t4() -> some View { Text("x").foregroundStyle(.h4) }
func t8(_ d: Date) -> String { d.formatted(.i3) }
func t9(_ d: String) throws -> Date { try Date(d, strategy: .i3) }
func tA(_ d: Date) -> String { d.formatted(.iso8601) }
func tB(_ d: String) throws -> Date { try Date(d, strategy: .iso8601) }
func tC(_ d: Date) -> String { d.formatted(.d3.year()) }
func tD(_ d: Date) -> String { d.formatted(.dateTime.year()) }
