// Attempt: leave the literal alone and write the library member as a static key-path constant instead
// (a generated static, not a rename; the B→C step would rewrite the literal into a reference to it).
// COMPILES and the key paths are equal wherever a key-path VALUE is expected.
import _גיך
import SwiftUI
extension Character { static var איז־פּוסטרױם־שליסל: KeyPath<Character, Bool> { \Character.isWhitespace } }
extension WritableKeyPath where Root == EnvironmentValues, Value == LayoutDirection {
    static var אױסלײג־ריכטונג־שליסל: WritableKeyPath<EnvironmentValues, LayoutDirection> { \EnvironmentValues.layoutDirection }
}
struct S { var c: Character }
struct W { var s: S }
print("explicit root:", \Character.isWhitespace == Character.איז־פּוסטרױם־שליסל)
print("composed with appending(path:):", (\W.s.c.isWhitespace) == (\W.s.c).appending(path: Character.איז־פּוסטרױם־שליסל))
let e: WritableKeyPath<EnvironmentValues, LayoutDirection> = .אױסלײג־ריכטונג־שליסל
print("implicit member, contextual root:", e == \EnvironmentValues.layoutDirection)
