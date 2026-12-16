# 0168: a Yiddish key-path component compiles, and is another key path. Behaviour proof (task 0229)

`repro.swift` builds against the generated wrapper modules (`build-library.sh`) and prints `DIFFERENT:` lines; `run.txt`
holds the runs at `-Onone` and `-O` with the commands and the toolchain.

| What | English | Yiddish (wrapper) | Same in both runs |
|---|---|---|---|
| `\Character.isWhitespace == \Character.איז־פּוסטרױם` | | `false` | yes (hash values differ too) |
| a `[AnyKeyPath: String]` filled with the English key path, read with the Yiddish one | found | `nil` | yes |
| `MemoryLayout<CGPoint>.offset(of:)` for `\.y` / `\.איגרעק` | `Optional(8)` | `nil` | yes |
| `\EnvironmentValues.layoutDirection == \EnvironmentValues.אױסלײג־ריכטונג` (the `@Environment` / `.environment` form, 11 of the 14 rows) | | `false` | yes |
| `String(reflecting:)` of the two key paths | `\Character.isWhitespace` | `\Character.איז־פּוסטרױם` | **no**: at `-O` both print the Yiddish name (identical wrapper bodies are merged). The names are therefore not evidence; equality, lookup and offset are |

Alternatives tried (`attempts.txt`):

1. `attempt-1-static-constant.swift` COMPILES and the key paths are EQUAL: the library declares a static key-path constant
   (`Character.איז־פּוסטרױם־שליסל`, `WritableKeyPath where Root == EnvironmentValues …`) and the literal is rewritten to a
   reference to it. It is not a rename (a new generated declaration per member, and B→C rewriting a key-path literal), and it
   needs the root type of every `\.x` (D-0171: the text does not show it; task 0226).
2. `attempt-2-static-as-function.swift`: the same constant where a key-path LITERAL is converted to a function
   (`filter(\.isWhitespace)`, `mapValues(\.count)`, the KEYPATH-AS-FUNCTION kind of D-0171): "error: no exact matches in call
   to instance method 'filter'". A key-path value does not convert; only a literal does.

Verdict: the Yiddish route written the way the library does it (a component inside the literal) is another key path (proof
above). Attempt 1 is a different design that works in value positions; see `0229-report.md`, finding F1.

## Ruling (orchestrator, tentative; F1 of `0229-report.md`): wontfix

(a) The RENAME route, which is what the library is (renames only, by the design), is proven different by the `DIFFERENT:` lines above.
(b) The route that is equal, a generated static constant per member with a B→C rewrite of the literal, is new library surface and
not a rename. For key paths it needs the root type of every `\.x`, which the B→C step does not have (D-0171; the compiler-index route is task 0226, scheduled after W11), and it fails wherever a literal converts to a function (`attempts.txt`, attempt 2).
The constant route's working sketch is recorded in the files named above (`attempt-1-static-constant.swift`, `attempts.txt`) so that a later feature can start from it: task 0232
(W12, not started).

Note F2: at `-O` the reflected name of the English key path is the Yiddish one (identical `@_transparent` wrapper bodies are merged;
`run.txt`), so the proof rests on equality, lookup and offset, which agree at `-Onone` and `-O`; the name line is recorded behaviour only.
