import SwiftUI
import Foundation
@_transparent public func _viaF<S: FormatStyle>(_ s: S) -> S { s }
@_transparent public func _viaF2<S: FormatStyle, T: FormatStyle>(_ s: S, like: T.Type) -> S where S.FormatInput == T.FormatInput, S.FormatOutput == T.FormatOutput { s }
@_transparent public func _viaP2<S: ParseStrategy, T: ParseStrategy>(_ s: S, like: T.Type) -> S where S.ParseInput == T.ParseInput, S.ParseOutput == T.ParseOutput { s }
extension ShapeStyle where Self == Color {
    // H2t: transparent local generic function
    public static var h2t: Color { @_transparent get {
        @_transparent func via<S: ShapeStyle>(_ s: S) -> S { s }
        let v = via(.red); return v } }
}
extension FormatStyle where Self == Date.ISO8601FormatStyle {
    public static var i5: Date.ISO8601FormatStyle { @_transparent get { let v = _viaF2(.iso8601, like: Self.self); return v } }
    public static var i6: Date.ISO8601FormatStyle { @_transparent get {
        @_transparent func via<S: FormatStyle, T: FormatStyle>(_ s: S, _: T.Type) -> S where S.FormatInput == T.FormatInput, S.FormatOutput == T.FormatOutput { s }
        let v = via(.iso8601, Self.self); return v } }
}
extension ParseStrategy where Self == Date.ISO8601FormatStyle {
    public static var i5: Date.ISO8601FormatStyle { @_transparent get { let v = _viaP2(.iso8601, like: Self.self); return v } }
}
