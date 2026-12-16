# 0059: View.body. LEFT OPEN: an attempt compiles

`repro.swift`: "type 'ו' does not conform to protocol 'View'" (a forwarding `גוף` does not satisfy `body`).
`attempts.txt`: `@_implements(View, body) var גוף: some View` fails (opaque `Body` cannot be inferred); the same with
`typealias Body = Text` fails; with `@_implements(בליק, Body) typealias גוףטיפּ = Text` AND `@_implements(בליק, body)
var גוף: Text` it **compiles** (attempt 2) and `run.txt` shows the Yiddish member is the witness (`גוף ran`).
Limits: the body's type must be written (an opaque `some View` cannot be, SwiftUI bodies are modifier chains; `AnyView`
works but changes the type); and every English name stays, now inside the attribute: Mode C would write `_implements`,
`body` and `Body` instead of `body`. `_implements` is an underscored attribute (D-0057 already uses one). Needs a decision.
