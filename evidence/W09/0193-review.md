# Tasks 0193, 0194, 0197: independent review of the fixes

Reviewer: independent of the implementer and of the tests' author; successor of a reviewer that was cut off
before writing anything. Date: 2026-12-15. Workspace `.worktrees/rev-0193`. Reviewed: the two changes on top of
`d11c3b6b` (`kxppxoxwqkul` activates the held tests, `kyzvtyzymqqo` is the fix): `Sources/GikhCore/ModeBRoles.swift`,
`ModeCKeyPaths.swift`, `ModeCTargetFacts.swift`, `ModeCBuiltins.swift`, `docs/b-to-c.md`, `docs/mode-b-lexer.md`.
Apple Swift 6.4.4, swift-syntax 604.0.0.

**Predecessor's scratch:** none found (no untracked file in the workspace, only an ordinary build under `.build`).
Nothing was reused.

**How.** Probes are English programs of my own, outside the tree (the job's temporary directory): compiled with
`swiftc -swift-version 6` and run; then `gikh to-yiddish`, `gikh to-hybrid --fallback-report`, back with
`gikh to-yiddish` on Mode C (byte comparison with Mode B), `gikh to-english` (byte comparison with the source),
`gikh implicit-imports`, `swiftc` with the library beside `gikh` (as the locked tests build), run again, outputs
compared. "Base" is the same pipeline with a `gikh` built from the sources of `d11c3b6b` (the four changed source
files restored, built into a scratch directory outside the tree, then put back; `jj st` showed only this report).
Nothing under `Tests/`, `scripts/`, `Spikes/` was touched; no code was fixed.

## Findings, most severe first

### F1. A compound name of a library member that has no wrapper no longer compiles (regression, loud)

The 0197 change makes a reserved word inside a compound name a name for every base name, also one that Mode B
keeps in English because the library does not wrap it. Before, B→C wrote the keyword's English there, which
happened to be the original's label.

```swift
import Foundation
let xs = [3, 1, 2]
let dropper = xs.drop(while:)
print(try dropper { $0 > 2 })
let urls = FileManager.default.urls(for:in:)
_ = urls
```

| | Result |
|---|---|
| English | `[1, 2]` |
| Mode C at `d11c3b6b` | `xs.drop(while:)`, `….urls(for:in:)`; compiles, `[1, 2]` |
| Mode C now | `xs.drop(בשעת:)`, `….urls(פֿאַר:אין:)`; `value of type '[Int]' has no member 'drop(בשעת:)'`, `value of type 'FileManager' has no member 'urls(פֿאַר:אין:)'` |

It is loud, and it is what the **call** of the same member already did before the change and still does
(`xs.drop(while: { $0 > 2 })` becomes `xs.drop(בשעת: …)` and is refused, at `d11c3b6b` too): A→B translates a
reserved-word label of a member whose base name it leaves in English, and nothing writes it back. So the new
behaviour is the consistent one and the root cause is not in this change. But it is a program that compiled
before and does not now, the implementer's report does not mention it, and `docs/b-to-c.md` §3.1 says only "a
compound name of a library member therefore names the wrapper". Wanted before merge: the consequence recorded
(§3.1 and the DECISIONS entry of 0197), and a task for the label of an unwrapped library member (call and
compound name alike). The example apps are not touched by it (their Mode C is unchanged, by the implementer's
comparison; not repeated here).

### F2. Three things the change does are held by no test (8 of 23 mutations survive)

Run per mutant: `swift build --build-tests`, then
`swift test --skip-build --filter 'T0193|T0194|T0197|T0156|T0134_5|W09_1_TargetFacts'` (62 tests in 8 suites; the
survivors were **not** run against the whole suite, to keep the run affordable). Each mutation was restored by
the script; at the end `jj st` shows only this report, and the tool was rebuilt from the unchanged sources.

| Mutation | Result |
|---|---|
| C0 control: the 0197 line removed (a keyword label in a compound name is a keyword again) | killed (`aReservedWordInACompoundNameIsAName`, `aReservedWordIsWrittenAsInTheCall`, `modeCCompilesAndMeansTheSame`, `theNameHasTheLabelsOfTheDeclaration`, …) |
| M01 0197: every keyword token of the tree is a name | killed (`aFileThatDeclaresTheNameKeepsIt`, `aLibraryMemberIsWrittenInEnglishWithOneFallbackEntry`, `aMemberTheFileDeclaresInAnExtensionStaysYiddish`, `aReservedWordInACompoundNameIsAName`, …) |
| M02 0197: only `in` and `for` | killed (`aReservedWordInACompoundNameIsAName`, `aReservedWordIsWrittenAsInTheCall`, `modeCCompilesAndMeansTheSame`, `theProgramOfEveryKeywordMeansTheSame`, …) |
| M03 0197: only in a compound name after a dot (member access) | killed (`aReservedWordInACompoundNameIsAName`, `modeCCompilesAndMeansTheSame`, `twoFilesWithoutTargetFacts`) |
| M04 0197: only the first label of the compound name | killed (`aReservedWordInACompoundNameIsAName`, `aReservedWordIsWrittenAsInTheCall`, `modeCCompilesAndMeansTheSame`, `theNameHasTheLabelsOfTheDeclaration`, …) |
| M05 0193: no descent into #if | killed (`aRootFromDictionary5StandsBackToo`, `modeCMeansTheOwnMember`, `theComponentStaysYiddishAndIsNotReported`, `withoutTargetFactsToo`) |
| M06 0193: only the first clause of an #if | killed (`aRootFromDictionary5StandsBackToo`, `modeCMeansTheOwnMember`, `theComponentStaysYiddishAndIsNotReported`, `withoutTargetFactsToo`) |
| M07 0193: the #if clause is skipped (#else/#elseif only) | killed (`aRootFromDictionary5StandsBackToo`, `modeCMeansTheOwnMember`, `theComponentStaysYiddishAndIsNotReported`) |
| M08 0193: one level of #if only (no recursion) | killed (`modeCMeansTheOwnMember`, `theComponentStaysYiddishAndIsNotReported`) |
| M09 0193: every binding anywhere inside the extension (nested types, locals) | killed (`control_whatIsNotAMemberDoesNotStandBack`) |
| M10 0193: R1 does not read the facts' extensionProperties (choice c undone) | **survives** |
| M11 0193: the prepass records no extension property | **survives** |
| M12 0193: R1 reads only the facts, not the file's own extensions | killed (`withoutTargetFactsToo`) |
| M13 0194: R2 does not read the facts' tupleLabels | killed (`modeCCompilesAndMeansTheSame`, `theLabelStaysYiddishAndIsNotReported`, `theTwoStepsCarryTheLabels`) |
| M14 0194: the tuple-label rule (§4.16) does not read the facts' tupleLabels (choice b undone) | **survives** |
| M15 0194: the prepass does not collect tuple literals | killed (`modeCCompilesAndMeansTheSame`, `theLabelStaysYiddishAndIsNotReported`) |
| M16 0194: the prepass does not collect tuple types | killed (`modeCCompilesAndMeansTheSame`, `theLabelStaysYiddishAndIsNotReported`, `theTwoStepsCarryTheLabels`) |
| M17 0194: label(of:) without its guards (`_`, function-type parameters) | **survives** |
| M18 facts text: extension-property lines written before tuple-label lines | **survives** |
| M19 facts text: tuple-label lines not written | killed (`theTwoStepsCarryTheLabels`) |
| M20 facts text: extension-property lines not written | **survives** |
| M21 facts: tupleLabels and extensionProperties not sorted (reverse order) | **survives** |
| M22 facts parse: tuple-label and extension-property lines read into each other's list | killed (`theTwoStepsCarryTheLabels`) |
| M23 0194: tuple labels put into extensionProperties too (R1 stands back for a tuple label) | **survives** |

What the survivors mean:

- **M10, M11, M20: the whole cross-file half of 0193 (flagged choice c).** No test has an own extension member in
  one file and the key path in another, in one step or through a facts file. My probe (c3 below) shows the code
  is right today; nothing would notice if it stopped being. This is the part that was added unasked, and it
  guards against a **silent** wrong value.
- **M14: flagged choice b** (§4.16 reads the target's tuple labels). Not held; a loud case either way.
- **M18, M21: the facts text.** No test has both new kinds in one facts file, so writing them in the wrong order
  (which `TargetFacts.parse` then refuses: I checked by hand that an `extension-property` line before a
  `tuple-label` line is refused with `not a line of a 'gikh-target-facts 1' file`) survives; so does an unsorted
  list. `T0134_5_FactsFormat` and `W09_1_TargetFacts` know nothing of the two kinds.
- **M23:** R1 standing back for a tuple label changes only which key path is written (identity), which the
  tests do not look at for that combination.
- **M17** is probably equivalent: Swift refuses a label on a function type's parameter, and a collected `_` is
  never a component's name. Not proved.

Wanted: tests (by someone other than the implementer) for M10/M11/M20 before the cross-file rule is relied on,
and for M18/M21; M14 and M23 with them.

### F3. Stale descriptions of what a name is (minor)

- `Sources/GikhCore/ModeBParser.swift`: `NameUse` is documented as "a token that swift-syntax parsed as an
  identifier (`identifier` or `dollarIdentifier` token kind)" and `keywordSpelling` as "a contextual keyword, or
  a keyword after `.` or as a label". Since 0197 a `keyword` token inside a compound name is a `NameUse` too.
- `docs/mode-b-lexer.md`, decision record item 2 ("Keyword uses vs names are read from swift-syntax's token
  kinds … Alt: a Gikh list of positions") now has one position as an exception and does not say so. §8.3 and
  §8.4 of the same document are right.

### F4. Nothing of this is in DECISIONS.md yet

The implementer lists seven choices plus the closing of limit 1 "for DECISIONS.md"; the change itself adds no
entry (the orchestrator's file). They must be recorded before merge, F1's consequence with them, and D-0135
choice 4 and D-0127 item 8 amended, or the choices are silent.

### Observation (older than this change, loud)

`struct Item: Identifiable { var id: Int; var name: String }` with `Item.init(id:name:)`: Mode C writes the
declaration's `id` in English (requirement) and the compound name `init(אײַדי:נאָמען:)`, refused by the compiler;
the call `Item(id: 2, name: "b")` is right (§4.9 item 3). Same at `d11c3b6b`. §3.1 says the call-label rules "were
not checked against compound names": this one was now, and it does not cover them. A task of its own.

## The three flagged choices

**(a) A member under `#if` counts in every clause. Sound; should stay.** It is forced as claimed: the locked
`aRootFromDictionary5StandsBackToo` has `var layoutDirection` in the `#else` of `#if true` and `expectKept`
requires the component to stay Yiddish (read in the test source). So the tests report's sentence "the tests pin
only the value there" is wrong for that test; that is a remark on the report, not a bug in the test, since B→C
cannot evaluate conditions in general and one rule for all clauses is the defensible reading. There is a
silent difference, the documented one (limit 7), and it is a change against `d11c3b6b`:

```swift
import CoreGraphics
extension CGPoint {
    #if false
    var y: String { "own y" }
    #endif
}
print(zzProbe(\CGPoint.y), CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])
```

English and Mode C at `d11c3b6b`: `stored at 8 2.0`. Mode C now: `computed 2.0`, no report row for `y`. The same
happens for the ordinary `#if os(iOS)` member on a macOS build. Value equal, identity not.

**(b) An own tuple label `offset` anywhere keeps `enumerated()`'s label Yiddish. Sound; should stay.** Probe:
`typealias Step = (offset: Int, element: String)` in one file; in another `steps.map(\.offset)`,
`steps[0].element`, `["x"].enumerated().map(\.offset)`, `p.element` on an enumerated element. At `d11c3b6b` the
two own lines are refused (`value of tuple type '״טראָט' … has no member 'offset'`); now the two `enumerated()`
lines are (`… has no member 'פֿאַררוקונג'`). Loud both ways; I found no silent case (the enumerated tuple has no
member of the Yiddish name, and an own member of that name would be in `declaredNames` already). It makes two
files behave as one. Not held by a test (M14).

**(c) Limit 1 of §4.17 closed unasked. Sound; should stay, but it needs a test (F2).** It turns a silent wrong
value into the right one, across files:

```swift
// Ext.swift
import CoreGraphics
extension CGPoint { var y: String { "own y" } }
extension String {
    #if os(macOS)
    var count: String { "own count" }
    #else
    var isEmpty: String { "x" }
    #endif
}
// main.swift
import CoreGraphics
print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y], "abc"[keyPath: \String.count], zzProbe(\String.isEmpty), ["a"].map(\.isEmpty))
```

English and Mode C now: `own y own count computed [false]`. Mode C at `d11c3b6b`: `2.0 3 computed [false]`. Its
price is the same silent difference as in (a), now target-wide, because the extended type is not compared with
the root: `extension CGSize { var y: String { "size y" } }` in another file makes `zzProbe(\CGPoint.y)` print
`computed` where English and `d11c3b6b` print `stored at 8`, unreported. I agree with not comparing the types (a
typealias or an own protocol the library type conforms to can carry the member), so the price is the right one
to pay; it should be said in the decision.

## What held (run)

- **0197.** English and Mode C print the same, B→C→B and B→A byte-exact: compound names with reserved-word
  labels after a dot, without a base, on a type, `init(for:)`, `init(in:where:)`, an enum case, over several
  lines, with backticks (kept), inside a ternary, inside a multi-line dictionary literal with a ternary, in an
  array literal, as an argument beside real `for:`/`in:` labels, in a string interpolation, in a `for … in …
  where` clause, in a `case` pattern before `default:`, after `try?`, before `as` and `is`, inside a closure with
  `in`. Reserved words as names elsewhere (properties after a dot, key-path components `\S.default`, tuple
  labels, enum cases `.default`/`.in(for:)`/`.where`, trailing-closure labels `} in: { } for: { }`, a statement
  label, a dictionary subscript `default:`) are unchanged and right. A wrapped library member (`first(where:)`,
  `contains(where:)`, `firstIndex(where:)`) compiles now where it did not. Readers of the roles (read): the
  B→C rules use only declarations or look tokens up by position; B→A writes the lexer's English for a name
  with a keyword spelling, as before; `ImplicitImports` reads module names only. `#selector(T.f(for:in:))` and
  `@_dynamicReplacement(for: f(in:))` get the declaration's Yiddish labels (text read; the program could not be
  compiled in Mode C for older reasons: `NSObject`, `@objc` and the attribute's name are translated).
- **0193.** Cross-file own members, also under `#if os(macOS)`/`#else` (above); R1 (b) compiled and run with the
  members in another file (`@Environment(\.dismiss) var title: Int` means the own member; `.environment(
  \.layoutDirection, .rightToLeft)` beside an own member in a clause that is not compiled still compiles and
  means the library's).
- **The facts.** `gikh target-facts` gives the same bytes for the files in either order and on a second run;
  lists sorted; `to-hybrid --target-facts <file>` gives the same tree as the one command (`diff -r`);
  `--no-target-facts` writes the English names again, as documented; a facts file with the two kinds in the
  wrong order is refused.
- **The tests.** The five activated files are byte-identical to `Tests/Fixtures/T0193/held/*.txt` (`cmp`).
  `python3 -I scripts/testlock.py verify`: 6 problems, the five copies `file is not locked` and the known one
  about commit `ab3683480`. Nothing else.

## Regressions

One full `swift test` at the change: `Test run with 1143 tests in 164 suites failed after 92.723 seconds with 76
issues`; the failing suites are the seven `T0157_*`/`T0158_*` ones and nothing else, 21 failing tests, red by
design. No failure came from the SDK (27.3 on the machine): nothing needed comparing with `d11c3b6b`.
`swift test --filter 'T0193|T0194|T0197|T0156'`: 46 tests in 6 suites pass.

## Do the documents describe the code?

Yes for `docs/b-to-c.md` §3.1, §4.9a (seven lists, the two new kinds, the file's order), §4.16, §4.17 (R1, R2,
the opt-out, limits 1, 2, 7) and `docs/mode-b-lexer.md` §8.3, §8.4, each compared with the code and with a
probe. Missing: F1's consequence in §3.1; the two places of F3.

## Not done

`scripts/check.sh` and `swift build -Xswiftc -warnings-as-errors` were not run; no app was built and no GUI
check made; the apps' Mode C comparison of the implementer was not repeated; KVO and `NSSortDescriptor` on a
wrapper's key path were not run; another module of the project (limit 2) was not constructed; the survivors
were not run against the whole suite. One command of mine mis-read a result twice (a base run had overwritten
the output directory I then read); both were rerun in separate directories and are not findings.

VERDICT: PASS WITH FINDINGS

Before merge: F4 (the decisions recorded) with F1's consequence documented and its task opened, and F3. F2's
tests: before the cross-file rule of 0193 is counted as done, at the latest with the lock of these suites.
