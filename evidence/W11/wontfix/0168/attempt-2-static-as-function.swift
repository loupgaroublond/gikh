// The same static constant where a key-path LITERAL is converted to a function (the KEYPATH-AS-FUNCTION kind of D-0171: `.mapValues(\.count)`,
// `.filter(\.isWhitespace)`): only a literal converts, a key-path value does not.
import _גיך
extension Character { static var איז־פּוסטרױם־שליסל: KeyPath<Character, Bool> { \Character.isWhitespace } }
let a = Array("a b").filter(\.isWhitespace)                    // the literal: converts to (Character) -> Bool
let b = Array("a b").filter(Character.איז־פּוסטרױם־שליסל)      // the constant: does not
