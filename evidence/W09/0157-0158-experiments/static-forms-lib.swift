import SwiftUI
import Foundation
@_transparent public func _via<S: ShapeStyle>(_ s: S) -> S { s }
@_transparent public func _viaF<S: FormatStyle>(_ s: S) -> S { s }
@_transparent public func _viaP<S: ParseStrategy>(_ s: S) -> S { s }
@_transparent public func _viaFc<S: FormatStyle, T>(_ s: S, _ same: (S) -> T) -> T { same(s) }
@_transparent public func _viaPc<S: ParseStrategy, T>(_ s: S, _ same: (S) -> T) -> T { same(s) }
@_transparent public func _viaC<S: ShapeStyle, T>(_ s: S, _ same: (S) -> T) -> T { same(s) }
extension ShapeStyle where Self == Color {
    // H1: top-level helper, two statements
    public static var h1: Color { @_transparent get { let v = _via(.red); return v } }
    // H2: local generic function
    public static var h2: Color { @_transparent get {
        func via<S: ShapeStyle>(_ s: S) -> S { s }
        let v = via(.red); return v } }
    // H3: closure proof, one expression
    public static var h3: Color { @_transparent get { _viaC(.red) { $0 } } }
    // H4: multi-statement closure
    public static var h4: Color { @_transparent get { { let v = _via(.red); return v }() } }
}
extension FormatStyle where Self == Date.ISO8601FormatStyle {
    public static var i3: Date.ISO8601FormatStyle { @_transparent get { _viaFc(.iso8601) { $0 } } }
}
extension ParseStrategy where Self == Date.ISO8601FormatStyle {
    public static var i3: Date.ISO8601FormatStyle { @_transparent get { _viaPc(.iso8601) { $0 } } }
}
extension FormatStyle where Self == Date.FormatStyle {
    public static var d3: Date.FormatStyle { @_transparent get { _viaFc(.dateTime) { $0 } } }
}
