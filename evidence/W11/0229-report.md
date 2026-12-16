# Task 0229: behaviour proofs for the fallbacks Yiddish would silently change

Toolchain: Apple Swift 6.4.4 (swiftlang-6.4.4.3.6), target arm64-apple-macosx27.0, SDK MacOSX27.3, language mode 6 for the
reproducers. The generated wrapper modules are built from `Sources/ביבליאָטעק/` with `wontfix/build-library.sh` (swiftc, the
language modes of Package.swift; no SwiftPM build). Regenerate every output with
`bash evidence/W11/wontfix/run-0229.sh <scratch-dir-outside-the-tree> [0098 0099 0100 0168]`. Programs run headless: in-memory
SwiftData stores, no window, no app launched, nothing terminated.

Every program that compiles was built and run at `-Onone` and `-O` (outputs equal except the one line named in F2).

| Task | Reproducer | Compiler error or the `DIFFERENT:` line | Alternatives tried | Result |
|---|---|---|---|---|
| 0168 | `wontfix/0168/repro.swift` → `run.txt` | `DIFFERENT: two key paths for one property compare unequal (\Character.isWhitespace == \Character.איז־פּוסטרױם is false)`; `DIFFERENT:` a `[AnyKeyPath: String]` finds the English key path but not the Yiddish one; `MemoryLayout<CGPoint>.offset(of:)` is 8 for `\.y`, `nil` for `\.איגרעק`; the `@Environment` key path `\EnvironmentValues.layoutDirection == \…אױסלײג־ריכטונג` is false (11 of the 14 rows) | static key-path constant + B→C rewrite: **compiles, equal** (value positions); in function positions: "no exact matches in call to instance method 'filter'" | **left open**: F1 |
| 0099 | `wontfix/0099/repro-behaviour.swift` → `behaviour.txt` (plus 0228's `repro.swift`, `compiler.txt`) | `DIFFERENT: #selector(אַפּליקאַציע.ענדיקן(_:)) is 'ענדיקן:', #selector(NSApplication.terminate(_:)) is 'terminate:'`; `DIFFERENT:` a menu item built with the Yiddish selector is missed by a lookup of its action by Apple's name | `@objc(terminate:)`: selector conflict (0228); static `Selector` constant + B→C rewrite: **compiles, equal** | **left open**: F1 |
| 0098, remainder | `wontfix/0098/repro.swift` → `compiler.txt` (`@main`); `repro-attribute.swift`, `run-members.swift` (member attributes) | `repro.swift:3:2: error: unknown attribute 'הױפּט'`; expansion `metadata: nil` where English gives `Schema.Attribute(.unique)` (`expansion.txt`); `DIFFERENT:` two inserts with the same unique code give 2 rows, not 1; the cascade rule is lost (child survives); `@Transient` property is stored | a type named הױפּט: "struct 'הױפּט' cannot be used as an attribute"; `originalName: "Attribute"`, Yiddish `@Model` as well, typealias: metadata still `nil` / "class 'Attribute' cannot be used as an attribute"; `main.swift` route: compiles, async main runs off the main thread (`DIFFERENT:` in `entry.txt`) | evidence ready; **left open** until task 0227 (below) |
| 0100, remainder | `wontfix/0100/repro.swift` → `compiler.txt` (method); `run-properties.swift` → `run.txt` (property) | `repro.swift:9:49: error: The לאָקאַליזירט־סטאַנדאַרט־אַנטהאַלט(_:) function is not supported in this predicate (from macro '״פּרעדיקאַט')`; `DIFFERENT:` `isEmpty` and `persistentModelID` through their wrappers stop the process in SwiftData ("Invalid KeyPath title.איז־לײדיק on Book points to a value type…", "Couldn't find \Book.בלײַביק־מאָדעל־אי״ד on Book…") where English fetches 1 row | control with Apple's name inside the Yiddish macro: compiles; `contains` (אַנטהאַלט): same error as the method | evidence ready; **left open** until task 0227 (below) |

## Findings

- **F1 (0168, 0099): an alternative compiles and behaves the same, so I did not close these two.** In both cases the Yiddish route
  as the library takes it today (a wrapper member inside the literal; an `@objc` forwarder) is proven different. But a generated
  static constant (`KeyPath` for 0168, `Selector` for 0099) written in the library, with B→C rewriting the literal (`\.x`,
  `#selector(…)`) into a reference to it, compiles and is equal to Apple's value (`wontfix/0168/attempts.txt`
  attempt 1: explicit root, composed with `appending(path:)`, implicit member with a contextual root all `true`;
  `wontfix/0099/attempts-0229.txt`: `terminate: true`). Limits, so that the decision is informed: it is new library surface per member
  (not a rename; compare D-0172 item 4 and D-0173 item 2), a rewrite of the construct that needs the root type of every `\.x`
  (D-0171: the text does not show it; task 0226), and for key paths it fails where a literal is converted to a function
  (`filter(\.isWhitespace)`, `mapValues(\.count)`; attempt 2's error). If the decision is "not a reduction, wontfix" (as with
  `@_implements`), the only edits are in the two task files: `status = "wontfix"`, `closed_reason` citing D-0172 item 3 and the
  proofs above, `evidence` = `repro.swift` + `run.txt` (0168) and `repro.swift` + `compiler.txt` + `repro-behaviour.swift` +
  `behaviour.txt` (0099).
- **F2: printed key-path names are unreliable at `-O`.** `String(reflecting:)` of `\Character.isWhitespace` prints `\Character.isWhitespace`
  at `-Onone` and the Yiddish name at `-O` (identical `@_transparent` wrapper bodies are merged). The proof uses equality,
  lookup and offset, which agree at both levels; the name line stays in `run.txt` as recorded behaviour.
- **F3 (0098's `@main`): the `main.swift` route is not equivalent.** A `main.swift` that calls `A.main()` instead of `@main` compiles; for an
  `async` main it runs off the main thread (`entry.txt`). With a sync or `@MainActor` main it is the same. It is a program-structure
  change, not a rename; listed so the decision can see it.
- **F4: the scratch library build is not the SwiftPM build.** `build-library.sh` compiles each generated module with swiftc at its
  manifest language mode, not through SwiftPM or the plugin; the wrappers are the same sources.

## What remains for 0098 and 0100 after task 0227

W11.1 judges a `wontfix` task only by `closed_reason`, an evidence reproducer and an evidence output (and, for a behaviour proof, a
D-entry cited); it does not look at report rows for a `wontfix` task (it does for `done`). So the two could be set today, but the
task text of both says "per macro / per member … or the entry stays", and 0227 still removes four macros (and the predicate's name)
under them; closing now would call those wontfix. After 0227 merges, per task set `status = "wontfix"`, a `closed_reason` that names
what is impossible (0098: `@main` unknown attribute; the member attributes' metadata lost, D-0172 item 3; 0100: the method error
and the property crash) and what 0227 removed, and `evidence` = the files listed in each task's 2026-12-16 note.

## Needs a decision

1. F1: close 0168 and 0099 as `wontfix` (the static-constant route is not a rename), or pursue it (a generator feature plus a B→C
   rewrite, with the function-position limit for key paths).
2. Whether 0098 and 0100 may be closed before 0227 lands (mechanically yes; the plan says wait).

## Checks

Every reproducer was re-run twice from clean scratch directories with `run-0229.sh`; the two runs and the recorded files are
byte-identical. `W00.4`: 229 task files valid. `W11.1` (still red overall): 12 problems, none about a task closed here (none is
closed): the five missing after reports; 0096, 0097, 0103 open; and 0098, 0099, 0100, 0168 "is 'open', neither done nor wontfix"
(left open on purpose, above). A simulation on a scratch copy of `tasks/` with those four set to `wontfix`, `closed_reason`
citing D-0172 and the evidence files named in each task note, leaves W11.1 with 8 problems and none about them (the 5 reports,
0096, 0097, 0103). `testlock.py verify`: 1388 locked file(s) verified.

## Ruling applied (orchestrator, tentative)

F1 decided: 0168 and 0099 are `wontfix` (the library is renames only; the equal static-constant route is new surface, needs the root
type of every `\.x` (D-0171, task 0226) and fails where a literal converts to a function). The sketch stays in
`wontfix/0168/attempt-1-static-constant.swift` and `wontfix/0099/alt-static-selector.swift`; follow-up task 0232 (W12, not started). F2 is in the
0168 README. 0098 and 0100 stay open; what to set after 0227 is in `tasks/0230-*.md`. W11.1 afterwards: 10 problems, none about 0168 or 0099
(the five after reports; 0096, 0097, 0098, 0100, 0103 open).
