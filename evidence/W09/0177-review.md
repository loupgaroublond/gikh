# Task 0177: independent review of the key-path rule (task 0156, D-0127, D-0135)

Reviewer: independent of the author. Date: 2026-12-14. Workspace `.worktrees/review2`, parent commit `717f2b63`.
Reviewed: `Sources/GikhCore/ModeCKeyPaths.swift` (change `uxtszyytozux`), `docs/b-to-c.md` §4.17, the suites
`T0156_1_KeyPathForms` and `T0156_2_KeyPathRules`, check `W09.13`, `bibliotek/macros-and-selectors.yaml`.

**How.** Probes are English programs, compiled and run with `swiftc`, then taken through `gikh to-yiddish`,
`gikh to-hybrid --fallback-report`, back through `gikh to-yiddish` (byte comparison) and `gikh compile`, and run
again; the two outputs are compared. Where it says "without the rule", the same Mode B was compiled with a copy of
the tool in which `KeyPathRules.plan` returns an empty plan. Mutations were made in `ModeCKeyPaths.swift`, one at a
time, and restored; the file is unchanged at the end (`jj st`: no changes). Nothing under `Tests/`, `scripts/` or
`Spikes/` was touched. Baseline: `swift test --filter T0156`, 18 tests pass; the whole suite, 1115 tests, fails
only in the `T0157_*` and `T0158_*` suites (22 tests, red by design).

## Findings, most severe first

### F1. An own extension member under `#if` is not seen: the library's member is silently meant (R1)

`OwnDeclarations.visit(ExtensionDeclSyntax)` reads only the `var`s that are direct members of the extension. A
member inside `#if … #endif` is skipped, so R1 writes the English name. §4.17 says this must not happen when "this
file declares a property W in an extension", and gives the reason: the English name "would silently mean the
library's member".

Input (one file):

```swift
import SwiftUI
extension EnvironmentValues {
    #if true
    var dismiss: Int { 1 }
    #endif
}
extension CGPoint {
    #if true
    var y: String { "own y" }
    #endif
}
print(EnvironmentValues()[keyPath: \EnvironmentValues.dismiss])
print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])
```

| | Output |
|---|---|
| English | `1`, `own y` |
| Mode C | `DismissAction(_presentationMode: …)`, `2.0` |
| Mode C without the rule | `1`, `own y` |

Mode C lines: `[keyPath: \״סביבה־ווערטן.dismiss]`, `[keyPath: \ק״ג־פּונקט.y]`, both reported as `key-path`. It
compiles without a warning. Without the `#if` lines the components stay Yiddish, as the locked test
`aMemberTheFileDeclaresInAnExtensionStaysYiddish` requires. This is a silent difference the rule introduces. The
input is rare (an own member with a library member's name, in an extension, under `#if`). D-0135 choice 4 defines
"declares in an extension" as a direct member, so the gap is the choice's, see below.

### F2. A tuple label declared in another file of the target: Mode C no longer compiles (R2)

R2 stands back for the labels of the tuple types and tuple literals of the same file. The target facts
(`declaredNames`) hold no tuple labels, so a label that another file declares is unknown and the word is written
in English.

Input, `Types.swift` and `main.swift`:

```swift
typealias Stat = (count: Int, name: String)
func stats() -> [(count: Int, title: String)] { [(3, "x")] }
```
```swift
let all: [Stat] = [(1, "a"), (2, "b")]
print(all.map(\.count))
print(stats().map(\.count))
```

| | Result |
|---|---|
| English | `[1, 2]`, `[3]` |
| Mode C | `אַלע.מאַפּירן(\.count)`, `stats().מאַפּירן(\.count)`; `gikh compile`: 2 errors, `value of tuple type 'Stat' (aka '(צאָל: Int, נאָמען: String)') has no member …` |
| Mode C without the rule | compiles, `[1, 2]`, `[3]` |

Loud, not silent, but a program that compiled before task 0156 does not compile after it, and a tuple typealias
or a function returning a labelled tuple in another file is ordinary code. With everything in one file the
components stay Yiddish and the outputs agree (probe run). §4.17 does not list this among its limits; it reads as
if "what the target declares" covered it.

### F3. Seventeen of 27 mutations of the rule survive the whole test suite

Each mutation was built and run against `T0156_*`; the survivors again against all 1115 tests (a survivor adds no
failure to the 22 of the baseline). A control (`R2 never applies`) is killed by 7 tests in both runs.

| Mutation | T0156 suites | Whole suite |
|---|---|---|
| R1 applies to every component (no `position == 0`) | survives | survives |
| R1 ignores the file's extension members | killed | |
| R2 ignores the names the program declares | killed | |
| R2 ignores the file's tuple labels (`own.tupleLabels`) | survives | survives |
| R2 ignores dictionary 5's tuple labels | survives | killed (`aNonCallableDictionaryTwoMemberOfThatNameKeepsIt`) |
| R2 accepts a word with several originals | killed | |
| R1(a) reads a root the target declares (`own.typeNames`) | survives | survives |
| R1(a) accepts a type name that several types have | survives | survives |
| R1(b) attribute: an own attribute of that name gives a root | killed | |
| R1(b) attribute: generic arguments allowed | survives | survives |
| R1(b) method: a trailing closure allowed | survives | survives |
| R1(b) method: a method the target declares gives a root | survives | survives |
| R1(b) method: the labels are not compared | survives | survives |
| R1(b): a labelled argument gives a root | survives | survives |
| R1(b): any argument, not only the first | survives | survives |
| A component with argument labels is rewritten | survives | survives |
| A component with generic arguments is rewritten | survives | survives |
| The target facts are ignored for names | killed | |
| The target facts are ignored for type names | survives | survives |
| Dictionary-2 entries with labels count as `var`s and types | survives | survives |
| R1(b) method: a name with argument names accepted | survives | survives |
| Tuple literals' labels are not collected | survives | survives |
| Tuple types' labels are not collected | survives | survives |
| R1's member table ignores the root | killed | |
| The fallback carries no task | killed | |
| R2 never applies (control) | killed | killed |
| R1 never applies | killed | |

Some survivors may change nothing a program can see (the two on a component's own labels and generic arguments, and
the one on labelled dictionary entries); I did not prove that. The others are conditions the documentation states
and no test holds: the whole of the same-file tuple-label rule (three mutations; my probe with
`[(count: 1, first: "a")].map(\.count)` shows the code is right today, and no test would notice if it were
removed), "the first component only", a written root the target declares, and every condition of the method row of
`key-path-roots:` (choices 1 and 2 of D-0135). The suites were locked before the implementer added these
conditions, so the tests do not cover what the lane decided beyond D-0127.

### F4. Limit 2 of §4.17 says more than was shown (unverified)

"A name declared by another module of the project is not in the target's facts: R2 writes English and the compiler
refuses it." The compiler refuses only when the type has no member of the English name. A type of another module
that has its own `ערשטער` and also inherits the library's `first` would compile and mean the library's member. I did
not construct it: my attempt (an own `Collection` type) failed to compile in Mode C for reasons outside this task
(the requirement rule does not rename `startIndex`, `endIndex`, `index(after:)`). Marked unverified; the sentence
in the document should say "refuses it, or means the library's member".

### F5. Observations

- `\.value` on a dictionary's element (`d.map(\.value)`) is written `value` by R2 and reported as `key-path`,
  because some library `var` is named so; it is a tuple label. `d.map(\.key)` and `$0.key` stay Yiddish and do not
  compile (`has no member 'שליסל'`). The second half is older than this task (tuple labels the library declares,
  beyond `offset` and `element`); the first is a wrong class in the report.
- The rule stands back for any name any file of the target declares, so one `count` anywhere keeps every `\.count`
  of the target on the wrapper, unreported. Decided and recorded (D-0127 item 5, task 0169); confirmed in the
  probes, not a new finding.

## What held

Run, English against Mode C, same output and byte-exact return to Mode B in every case: `\String.isEmpty ==
\String.isEmpty`, `map(\.isEmpty)`, `map(\.first)`, `map(\.utf8.isEmpty)`, `map(\.lastPathComponent)`, `\.[0]`,
`\.first?.first`, `\.indices.isEmpty`, a literal over two lines (`\.first!` / `.isEmpty`), a literal inside a string
interpolation; `@Environment(\.dismiss)`, `@Environment(\.layoutDirection)` beside an own `layoutDirection`,
`@SwiftUI.Environment(\.undoManager)`, `.environment(\.layoutDirection, …)`,
`\EnvironmentValues.layoutDirection == \EnvironmentValues.layoutDirection`; own members under `#if` in a type of
another file and a member of a local type (they stay Yiddish, correctly); tuple labels of the same file. Every
English component had its row in the fallback report with class `key-path` and task 0168. Dictionary 2 today has
214 `var` entries, no Yiddish word with two English names and no English name with two Yiddish words (read from
`bibliotek/manifest.yaml`).

Only read, not run: `MacroSelectorDictionary.swift`, `MacroSelectorLoader.swift`, the generator changes, check
`W09.13`, the apps' Mode C. No SIL was read. Several probes could not be compiled in Mode C for reasons outside the
rule (A→B translates names the library does not wrap: `MemoryLayout`, `PartialKeyPath`, `Progress`,
`transformEnvironment`), so KVO, `NSSortDescriptor(keyPath:)` and `MemoryLayout.offset(of:)` were not compared by
my own programs; for the offset the locked fixture `forms` does it.

## D-0135's eight choices

| Choice | Verdict |
|---|---|
| 1. A method row needs a member call with exactly the entry's labels and no trailing closure | Sound. Not held by any test (F3) |
| 2. No root is read when the target declares the method's base name | Sound. Not held by any test (F3) |
| 3. A root may carry generic arguments; other roots and inherited members are left to R2 | Sound. The stand-back for a root the target declares is not held by any test (F3) |
| 4. "Declares the word in an extension" is a `var` with a plain name directly in an extension of the file | **Too narrow**: members under `#if` are missed and the result is a silent difference (F1). The same visitor should descend into `#if` blocks |
| 5. The class stands after `variadic` | No objection |
| 6. The class is optional in the configuration | No objection; tested (`withoutATaskForTheClassTheFallbackHasNone`) |
| 7. Nothing checks the `key-path-roots:` names against dictionary 2; a drifted row is inert | Agreed that it is inert (the lookup is by the Yiddish name; a name that no longer exists matches nothing). Task 0176 covers the check |
| 8. Section numbers | No objection |

Nothing in the code was found to be decided silently beyond these eight; F2 is a consequence nobody recorded, and
belongs in §4.17's limits or, better, in the target facts.

## Proposed tasks

1. F1: read extension members under `#if`; a test with the input above.
2. F2: tuple labels of the target in the target facts (or R2 stands back differently); a test with the two files.
3. F3: tests for the surviving conditions, written by someone other than the implementer.
4. F4: correct the sentence of limit 2, or construct the case.

VERDICT: PASS WITH FINDINGS
