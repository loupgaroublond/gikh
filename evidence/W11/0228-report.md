# Task 0228: wontfix reproducers for the fallbacks the compiler forbids

Toolchain: Apple Swift 6.4.4 (swiftlang-6.4.4.3.6), target arm64-apple-macosx27.0, SDK MacOSX27.3, language mode 6.
Everything is under `evidence/W11/wontfix/<id>/` (`repro.swift`, `compiler.txt`, `attempts.txt`, `README.md`, and
`run.txt` where an attempt was run); regenerate with `bash evidence/W11/wontfix/run.sh <scratch>` (run twice from clean
copies; same errors both times).

| Task | Class | Reproducer | Compiler error (first line of `compiler.txt`) | Alternatives tried | Result |
|---|---|---|---|---|---|
| 0059 | requirement `View.body` | `0059/repro.swift` | `repro.swift:9:8: error: type 'ו' does not conform to protocol 'View'` | `@_implements` routes (compile with a written type, fail with `some View`; 4 English names vs 1) | wontfix (ruling) |
| 0060 | requirement `App.body` | `0060/repro.swift` | `repro.swift:8:8: error: type 'ו' does not conform to protocol 'App'` | `@_implements` pair (4 English names vs 1; fails with `some Scene`) | wontfix (ruling) |
| 0092 | requirement `id` etc. | `0092/repro.swift` | `repro.swift:5:8: error: type 'P' does not conform to protocol 'Identifiable'` | `@_implements` pair (4 vs 1; fails with opaque) | wontfix (ruling) |
| 0093 | override | `0093/repro.swift` | `repro.swift:5:19: error: method does not override any method from its superclass` | `@objc(loadView) override`: same error; `@objc(loadView)` without override: selector conflict | wontfix |
| 0094 | enum-case-pattern | `0094/repro.swift` | `repro.swift:13:5: error: switch must be exhaustive` (and `:20:29: 'let' binding pattern cannot appear in an expression`) | custom `~=` operator: error; optional property as pattern: error | wontfix |
| 0095 | variadic | `0095/repro.swift` | `repro.swift:3:11: error: cannot pass value pack expansion to non-pack parameter of type 'Any'` | `let דרוקן = print`: missing arguments; `Any...` forwarded: compiles, prints `[1, 2]` not `1 2`; spread: error | wontfix |
| 0099 | selector | `0099/repro.swift` | `repro.swift:7:9: error: argument of '#selector' refers to instance method 'ענדיקן' that is not exposed to Objective-C` | `@objc` on the forwarder: **compiles, selector is `ענדיקן:` not `terminate:`**; `@objc(terminate:)`: conflict | **left open**, behaviour kind (task 0229) |
| 0107 | disfavored original | `0107/lib.swift` + `repro.swift` | `repro.swift:8:27: error: ambiguous use of 'init'` | English call `Button(t) { }`: ambiguous too; one module: ambiguous; wrapper not disfavored: compiles, changes English resolution; wrapper with a more specialized signature: compiles (F2) | wontfix (ambiguity reproduces) |
| 0127 | attribute | `0127/repro.swift` | `repro.swift:2:13: error: unknown attribute 'אַנטלױפֿנדיק'` | typealias of that name: same; typealias of the function type: not escaping | wontfix |
| 0128 | builtin-label `keyPath:` | `0128/repro.swift` | `repro.swift:3:1: error: non-nominal type 'Any' cannot be extended [#NominalTypes]` | protocol extension: works only for adopting types (`"abc"[שליסלװעג: …]` fails) | wontfix |
| 0129 | tuple-label | `0129/repro.swift` | `repro.swift:2:89: error: cannot convert value of type 'EnumeratedSequence<[String]>.Element' (aka '(offset: Int, element: String)') to specified type '(פֿאַררוקונג: Int, עלעמענט: String)'` | member access by Yiddish label: no member; relabelling function: compiles but other type, a reimplementation | wontfix |

## Findings

- **F1 (0059, 0060, 0092): `@_implements` compiles.** Not tried in the W07 experiments (E11, E16). With a written
  body type, `@_implements(View, body) var גוף: Text` and `@_implements(View, Body) typealias …` make a fully Yiddish
  conformance that the compiler accepts and runs. Reasons it is not obviously a reduction: the English requirement names
  are the attribute's arguments, so Mode C writes `_implements`, `body`, `Body` (3 Latin names) where it writes `body` (1)
  today (`id`: `_implements`, `id`, `ID`); real bodies have unwritable opaque types (`some View` fails; `AnyView` compiles
  but changes the type); `_implements` is an underscored attribute (D-0057's precedent). I left the three tasks open as
  instructed; if the decision is "no reduction, wontfix", the files are ready (only status, `closed_reason`, `evidence`
  need setting).
- **F2 (0107): a more specialized wrapper outranks a disfavored original.** `init(_ title: String, פּעולה:)` beats SwiftUI's
  generic `init<S: StringProtocol>`. It is another declaration (a `Substring` title reaches only the original), and the
  22 signatures are not all generic. 0107 is closed on the plan's rule (the ambiguity of the plain wrapper reproduces).
- **F3 (0099): `@objc` forwarder compiles with another selector**: task 0229's kind.
- **F4 (0095, 0129): reimplementations compile** (`Any...` joiner, relabelling `enumerated`): not renames (D-0172 item 4).

## Needs a decision

1. 0059, 0060, 0092: wontfix despite F1 (no English removed, some added), or pursue `@_implements`.
2. 0099: hand to 0229 as a behaviour proof, or accept `@objc` forwarders.
3. 0107: confirm wontfix over F2.

## Checks

W11.1 prints no problem line for 0093, 0094, 0095, 0107, 0127, 0128, 0129 (its 15 problems: the five missing after
reports, and tasks 0059, 0060, 0092, 0096, 0097, 0098, 0099, 0100, 0103, 0168 open). W00.4: 229 task files valid.
`testlock.py verify`: 1388 locked files verified.

## Rulings of the orchestrator (tentative, to DECISIONS.md)

0059, 0060, 0092 closed wontfix: the `@_implements` route keeps the English requirement name in Mode C and adds
`_implements`, `Body`/`ID` (1 English name today, 4 by the route), fails with `some View`/`some Scene`/opaque types
(recorded in `attempts.txt` of each), and is underscored. 0099 stays open and goes to task 0229 (note added there).
0107 closed; F2 recorded in its README. 0095 and 0129 closed; F4 are reimplementations, not renames.
