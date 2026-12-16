# 0092: protocol requirements (`id`, `body`, ...). LEFT OPEN: an attempt compiles

`repro.swift`: "type 'P' does not conform to protocol 'Identifiable'". `attempts.txt`: `@_implements(Identifiable, id)`
alone fails (the associated type `ID` is not inferred, the compiler offers `ObjectIdentifier`); with
`@_implements(Identifiable, ID) typealias אײַדיטיפּ = Int` as well it **compiles**, and `run.txt` shows generic code
reaches the Yiddish member (`אײַדי ran`, `7`). English left: `_implements`, `id`, `ID` instead of `id`. Same decision as 0059.
