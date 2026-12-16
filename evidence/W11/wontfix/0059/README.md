# 0059: View.body: wontfix

`repro.swift`: "type 'ו' does not conform to protocol 'View'" (a forwarding `גוף` does not satisfy `body`). That is the plain route and its error.

A route that compiles exists: `@_implements(בליק, Body) typealias גוףטיפּ = Text` with `@_implements(בליק, body) var גוף: Text` (`attempts.txt` attempt 2; `run.txt`: the Yiddish member is the witness). It is not a reduction:
- English names in Mode C: today 1 (`body`); by this route 4 (`_implements` twice, `Body`, `body`). Mode B is Yiddish either way; W11 counts the English in Mode C, and this adds to it.
- It does not compile with `some View`, which every real SwiftUI body uses (its type is an unwritable modifier chain): `attempts.txt` attempts 1 and 3, "error: type 'ו' does not conform to protocol 'View'" (the associated type `Body` is not inferred from an opaque type). `AnyView` compiles but changes the type.
- `_implements` is an underscored attribute.
