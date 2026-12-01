# Task 0106: independent review (reviewer-0106-0121)

Reviewer: reviewer-0106-0121 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/review-0106-0121` at `87bd0e84`
(contains da498b20, 7d4d4f7e, 076651b3, 7fd394ba, 518d302e). Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-0106-0121/`.
Per the orchestrator's resumed brief (economy, D-0094) I did not rebuild the package or rerun `bridge --generate` or
the suite; I relied on `evidence/W07/check-non-gui-518d302.log` for the full run and probed with standalone `swiftc` only
where I doubted. No jj/git writes; no locked file touched.

## What holds

- **Nothing bent.** `python3 -I scripts/testlock.py verify`: `lock: 813 locked file(s) verified`.
  `shasum -a 256 lexicon/canonical.yaml`: `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`, as required. `cmp` of
  `Tests/GikhCoreTests/W07_10_LatinLetters.swift` with `Tests/Fixtures/W07/t0106/held/W07_10_LatinLetters.swift.txt`: identical.
  No rule in the source diff names a symbol or fixture (the only `CGPoint`/`CGSize` strings outside comments are the
  generated manifest embedded in `CompiledBibliotek.swift`). F9 keys on the attribute value only.
- **Full run** (orchestrator's, `check-non-gui-518d302.log`): W07.1 (includes `--generate --check`, the reproducibility
  check), W07.8 and W07.10 pass; the only failures are W00.7, W04.12, W07.9, all expected. I did not repeat the 11 to
  14 minute regeneration; W07.1 re-probes and compares, which is the reproducibility question (4).
- **CGFloat finding (question 2) reproduced.** Key-path and unapplied-init probes, SDK 27.2, `swiftc -typecheck -swift-version 5`:

  | imports | `\CGPoint.x`, `\CGSize.width`, `\CGRect.size.height` as `CGFloat` | `CGPoint.init(x:y:)` as `(CGFloat,CGFloat)` | as `(Double,Double)` |
  |---|---|---|---|
  | Foundation / CoreFoundation | error (they are `Double`) | error | compiles |
  | CoreGraphics / SwiftUI / Foundation+SwiftUI | compiles | compiles | compiles |

  So "probe with every SDK module imported" is right for the context apps have (the umbrella). The four corrected
  wrappers (`״יסוד.swift:158,169,191,208`) now have exactly the originals' type; the initializers at
  `״יסוד.swift:152,202` do have real `Double` overloads (third column).
- **Other typedef-backed types.** In the library, every remaining `Swift.Double` from a Clang synthesis is one of the six
  probed declarations. `TimeInterval`/`CFTimeInterval` are typealiases of `Double` (same type, nothing to correct);
  `ObjCBool` is printed as such (`״יסוד.swift:590`); `clang:AppKit` and `clang:CoreGraphics` print `CGFloat` correctly
  (`״אַפּ־כּלים.swift:139,188`, `״קערן־גראַפֿיק.swift`). `replacingDoubles` replaces every standalone occurrence,
  so optionals, arrays, closures and tuples are covered as long as the declaration is formable.
- **F6, F7, F9** read correctly against D-0074. F9: the SDK marks every `Range<Int>` initializer of SwiftUI/SwiftUICore
  (and `ForEach.create`) with `@_semantics("swiftui.requires_constant_range")`; the removed type rule caught nothing
  the attribute does not.
- **18 words (question 7).** Only `lexicon/suggested.yaml` and `lexicon/candidates.yaml` changed (additions only, 0
  deleted lines). None of the 18 words or their 14 variants is a word of any of the 115 keyword rows of
  `CompiledKeywordTable.swift`; none duplicates an existing canonical or suggested word.

## Findings

**1. must-fix: H2 is wrong for a generic autoclosure; the library now makes valid English code ambiguous.**
`InterfaceReading.swift` (`finish`, `!p.isAutoclosure`) and the D-0075 change to `scripts/checks/W07.8.sh`
(`reachable_params`) rest on D-0074 item 4, "an `@autoclosure` parameter is never a trailing closure". That is false
when the autoclosure's result is a generic parameter: a trailing closure can then *be* the value. Reproduction
(scratch `xm/`): `Lib.swift` = the wrapper exactly as at `Sources/ביבליאָטעק/״גיך/״גיך.swift:349-357`, compiled as a
separate module; `main.swift`:
```swift
import Lib
var f: [String: () -> Int] = ["z": { 1 }]
let c = f["z"] { 5 }          // plain Swift: compiles, Dictionary.subscript(_:default:), c() == 1
```
```
main.swift:3:10: error: ambiguous use of 'subscript'
```
With `@_disfavoredOverload` restored (scratch `h2.swift`) it compiles and runs (`1 5`), English and Yiddish both
resolve as before (`d["x", default: 3]`, `d["x", געוויינטלעך: 3]`, `+=` through both). A concrete autoclosure is not
reachable (`func g(_: Int, _: @autoclosure () -> Bool)`; `g(1) { true }` → `add () to forward '@autoclosure'
parameter`), so the correct rule is: *an `@autoclosure` last parameter counts as a trailing closure when its result
type is a generic parameter (or a function type)*. It is the only wrapper affected (the other two autoclosures,
`״גיך.swift:87,99`, are not last). Fix: amend D-0074 item 4, restore the attribute through that narrower rule, and a
second reviewed lock change to W07.8.sh's `reachable_params`. Check whether task 0110's W07.9 fixture cases 14 and 15
(D-0084 item 6: "assume task 0106's H2 rule") encode the wrong rule too. Rare in apps, but it breaks D-0061's
guarantee ("English code compiles unchanged with the library imported"), which is why I mark it must-fix, as a
follow-up task rather than a revert.

**2. should-fix: no unit test of the probe's decision.** The implementer says so too. Pure, public functions to pin:
`BibliotekTypeProbe.assignments` (empty set first, then by size, lexicographic; count 2^n); `replacingDoubles` (not
`Swift.DoubleWidth`, not `X.Swift.Double`, each standalone occurrence in `[Swift.Double]?`, `(Swift.Double) -> Void`,
tuples); `line(name:cgfloat:)` for each form; `correction(compiling:)` for `[[]]` → nil, `[[0]]` → correction,
`[]` → failure "no assignment", `[[0],[1]]` → failure "2 assignments"; `apply` only on a matching
input/namespace/kind/type; the manifest round trip `load(text).text == text` with `typeCorrections`. The error-line
parser and the 8-occurrence stop live in the executable (`Sources/gikh/BridgeCommand.swift`, `typeCorrections`), so
they cannot be unit-tested: move the parser (swiftc output → failing line indices, "error outside a probe" →
failure) into GikhCore and test it on canned output.

**3. note: the probe cannot attribute an overloaded function or initializer.** For a function or initializer the probe
is an unapplied reference with a contextual type, so it answers "some overload has this type", not "the synthesized
declaration has it". `CGPoint.init(x:y:)` type-checks with both `(Double,Double)` and `(CGFloat,CGFloat)`, and the
as-synthesized line wins. The result here is acceptable (a real `Double` overload exists and the wrapper forwards to
it; a Yiddish call with `CGFloat` arguments converts and gives the same value), but the wrapper wraps the clang
`CGFloat` memberwise initializer in the manifest while forwarding to the overlay's `Double` one. Suggest: when the
as-synthesized line and another assignment both compile for a function or initializer, print it in the probe summary
so a reader sees the choice.

**4. note: context dependence.** In a file that imports only Foundation and ״יסוד, `p.איקס` is `CGFloat` while `p.x` is
`Double`. Unreachable from the apps (they import the umbrella); worth one sentence in `docs/bibliotek-generator.md`
§14 "Host and SDK" if not already there.

**5. note (F7):** the Latin list misses Mathematical Alphanumeric Symbols (U+1D400–1D7FF, e.g. `𝐚`) and other scripts
(Greek, Cyrillic) are not refused at all. Mode B is 100% Yiddish, so an allow-list ("every letter is Hebrew script")
would be the stricter rule. Not required by D-0074.

**6. note (F6):** values are compared in order but labels are not (D-0074 item 2), and a parenthesised value `(p0)` is
refused. Both are on the safe side.

## D-0092, the eight choices

1 right (verified above). 2 right. 3 right. 4 right, add the multi-overload print of finding 3. 5 right for this SDK
(only CoreFoundation/Foundation syntheses print `CGFloat` as `Double`). 6, 7, 8 right.

## Disk

No build was made in the workspace (its `.build` is 12K, left by jj workspace creation tooling); scratch holds only
probe sources and two small binaries, removed at the end with the workspace.

VERDICT: AGREES WITH FOLLOW-UPS
