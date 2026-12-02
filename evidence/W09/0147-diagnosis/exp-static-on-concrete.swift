import SwiftUI
import Foundation
@_transparent public func _via<S: ShapeStyle>(_ s: S) -> S { s }
@_transparent public func _viaF<S: FormatStyle>(_ s: S) -> S { s }
@_transparent public func _viaP<S: ParseStrategy>(_ s: S) -> S { s }
@_transparent public func _viaP2<S: ParseStrategy>(_ s: S, _ t: S.Type) -> S { s }
extension ShapeStyle where Self == Color {
    public static var royt3: Color { @_transparent get { let v = _via(.red); return v } }
}
extension ShapeStyle where Self == HierarchicalShapeStyle {
    public static var sec3: HierarchicalShapeStyle { @_transparent get { let v = _via(.secondary); return v } }
}
extension FormatStyle where Self == Date.FormatStyle {
    public static var dt3: Date.FormatStyle { @_transparent get { let v = _viaF(.dateTime); return v } }
}
extension FormatStyle where Self == Date.ISO8601FormatStyle {
    public static var iso3: Date.ISO8601FormatStyle { @_transparent get { let v = _viaF(.iso8601) as Date.ISO8601FormatStyle; return v } }
}
extension ParseStrategy where Self == Date.ISO8601FormatStyle {
    public static var iso3: Date.ISO8601FormatStyle { @_transparent get { _viaP2(.iso8601, Date.ISO8601FormatStyle.self) } }
}
func t1() -> some View { Text("x").foregroundStyle(.royt3) }
func t2() -> some View { Text("x").foregroundStyle(.sec3) }
func t3(_ d: Date) -> String { d.formatted(.dt3) }
func t4(_ d: Date) -> String { d.formatted(.iso3) }
func t5(_ d: String) throws -> Date { try Date(d, strategy: .iso3) }
