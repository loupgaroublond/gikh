# 0107: a disfavored original: wontfix (the ambiguity reproduces)

Two files, as the library is a separate module: `lib.swift` (module `Lib`: the wrapper of SwiftUI's
`@_disfavoredOverload init<S: StringProtocol>(_:action:)`, closure label `פּעולה`, itself `@_disfavoredOverload` per D-0061
item 2) and `repro.swift` (`קנעפּל(t) { }`): "error: ambiguous use of 'init'", the two candidates being SwiftUI's and Lib's.
`attempts.txt`: the English call `Button(t) { }` is ambiguous too once Lib is imported (attempt 1); in one module the same
(attempt 4). Attempts that compile: the wrapper without `@_disfavoredOverload` (attempt 2: then every English
`Button(t) { }` takes the wrapper, the resolution change D-0057 forbids) and a wrapper with a MORE SPECIALIZED signature
(`String` instead of generic `S`, attempt 3: it outranks the disfavored original, but it is another declaration; a
`Substring` title still reaches only the original, and the generator has no general way to specialize every one of the
22 signatures). A route for a decision, not the wrapper D-0060 asks for.

F2 in short: the more specialized wrapper (attempt 3) is a different declaration, not a wrapper of the original's shape; a `Substring` title still reaches only the original.
