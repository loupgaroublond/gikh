import SwiftUI
import Foundation
extension ShapeStyle where Self == Color {
    public static var roytSelf: Color { @_transparent get { Self.red } }
    public static var roytBare: Color { @_transparent get { red } }
    public static var roytDot: Color { @_transparent get { .red } }
    public static var gelBare: Color { @_transparent get { yellow } }
}
extension ShapeStyle where Self == HierarchicalShapeStyle {
    public static var secBare: HierarchicalShapeStyle { @_transparent get { secondary } }
}
extension FormatStyle where Self == Date.FormatStyle {
    public static var dtSelf: Date.FormatStyle { @_transparent get { Self.dateTime } }
    public static var dtBare: Date.FormatStyle { @_transparent get { dateTime } }
}
extension FormatStyle where Self == Date.ISO8601FormatStyle {
    public static var isoBare: Date.ISO8601FormatStyle { @_transparent get { iso8601 } }
}
extension ParseStrategy where Self == Date.ISO8601FormatStyle {
    public static var isoBare: Date.ISO8601FormatStyle { @_transparent get { iso8601 } }
}
func t0() -> some View { Text("x").foregroundStyle(.red) }
func t1() -> some View { Text("x").foregroundStyle(.roytSelf) }
func t2() -> some View { Text("x").foregroundStyle(.roytBare) }
func t3() -> some View { Text("x").foregroundStyle(.roytDot) }
func t4() -> some View { Text("x").foregroundStyle(.gelBare) }
func t5() -> some View { Text("x").foregroundStyle(.secBare) }
func t6(_ d: Date) -> String { d.formatted(.dtSelf) }
func t7(_ d: Date) -> String { d.formatted(.dtBare) }
func t8(_ d: Date) -> String { d.formatted(.isoBare) }
func t9(_ d: String) throws -> Date { try Date(d, strategy: .isoBare) }
func tA(_ d: Date) -> String { d.formatted(.iso8601) }
func tB(_ d: String) throws -> Date { try Date(d, strategy: .iso8601) }
