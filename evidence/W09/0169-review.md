# Review of task 0169 (independent; one round)

Reviewer: a fresh agent that wrote none of the lane's code. Workspace `t0169`, review change on top of
`yuxmtlxw`. Scratch under the job's tmp directory (deleted at the end). Status: complete.

## Findings, most severe first

### F1 (BLOCKS part B): the guard accepts a key path that an AUTOCLOSURE captures, which is a value

`keypaths_by_line` accepts as "the closure conversion" any `partial_apply [callee_guaranteed] [on_stack]` of
a function whose demangled name starts with `implicit closure #`. An `@autoclosure` argument is also an
`implicit closure #N () -> T`, non-escaping, so it is also `[on_stack]`. A key path stored in a `let` and
captured by an autoclosure therefore passes as "only converted to closures", although the autoclosure uses
it as a value (prints it, compares it, hands it on).

Pair (A/C, made-up, compiled with the self-test's flags; `extension Array { var size }` stands in for the
wrapper):

```swift
@inline(never) func show(_ s: @autoclosure () -> String) -> String { s() }
func f() -> String {
    let kp = \[Int].count          // Mode C: \[Int].size
    return show("\(kp)")
}
```

With the patch as proposed: line 4 is marked `key paths: only converted to closures` and an entry listing
it as KEYPATH-AS-FUNCTION is **LISTED** (the resolution check passes). Running the two programs prints
`\Array<Int>.count` in Mode A and `\Array<Int>.size` in Mode C (the key path's description carries the
property's name), and `kp == \[Int].count` inside the autoclosure prints `true` / `false`. So a real
behaviour difference would pass W09x.11. The same holds when the autoclosure is on the same line as the
`let` (the self-test fixture's line 7, below). `??`, `&&`, `||`, `assert` are `@_transparent`: their
autoclosures are inlined at `-Onone` and the guard refuses those (the KeyPath is used directly); a user's or a
library's non-transparent `@autoclosure` parameter is what opens the hole.

Not a hole (refused as proposed): an unapplied method of a key-path literal (`[1].map((\[Int].count).tag)`,
a curry thunk; refused, its capture is not handed over as the proposed shape expects).

**Fix** (applies with `git apply` on top of the proposed patch; in full in "Corrected diff" below): the
callee must be the compiler's key-path-as-function closure, recognised by its body: exactly one capture
named `$kp$` (a name the compiler synthesises and that source cannot spell), used only by reference counting
and by `apply` of `swift_getAtKeyPath`. The self-test fixture gains line 7 (the autoclosure case), the
planted list an entry for it, and the part-2 case expects `REFUSED Main:7:`. With the fix charts
`WeatherStore:74` is still marked and listed, and W09c.11 and W09.14 pass.


### F2 (BLOCKS, a hole in the locked helper that predates 0169, part 3): `sil_parity.py` erases the module of an extension, so cli `TextStatistics:44` and any key path VALUE of the same shape pass unseen

The lane's finding is **true**. I kept the SIL of a W09a.11 run (`parity.sh 11 cli` with the work directory
copied out). At `TextStatistics.swift:44:39` Mode A forms `keypath $KeyPath<Substring, Int>` with
`id @$sSlsE5countSivg`, demangled `(extension in Swift):Swift.Collection.count.getter`. Mode C forms it
with `id @$sSl007___EhcveE009gdbBcubybSivg`, demangled `(extension in _גיך):Swift.Collection.צאָל.getter`.
These are two different declarations and two different key paths, and W09a.11 passes.

**Why the check does not see it.** Two rules of `normalize()` combine:
1. `re.sub(r"\(extension in [^)]*\):", "(extension):", text)` (line 289, since `e27faa58`) erases the
   extension's module, so `(extension in Swift)` and `(extension in _גיך)` print the same.
2. `sub_idents(text, norm_ident)` maps each identifier to its name class. The cli declares a member
   `count` that Mode B calls `צאָל` (`״װאָרט־אָפֿטקײט`), so `count` and `צאָל` are one class.

After both rules the two references print identically. In charts the original `Array.count` is not an
extension member, so `Swift.Array.count` and `(extension):Swift.Array.count` still differ, and the line shows.

**Can it change behaviour? Yes, as a value.** I built a made-up pair with a real second module named in
Yiddish (`ליב`, `extension Collection { @_transparent public var צאָל: Int { count } }`) and an own member
`count`/`צאָל`. In it, `let k = \Substring.count` (Mode C `\Substring.צאָל`) and `return "\(k)"`.
- The locked helper, and the helper with the proposed patch, say "Mode C resolves every reference as Mode A
  does".
- The built programs print `\Substring.count` and `\Substring.צאָל`.

D-0168 item 2 rules such a key path value NOT listable, and this helper never shows it. In the five apps today
the only such line is cli:44. There the key path is converted to a closure (the patched helper marks it
`only converted to closures`), so the apps hide no behaviour difference now. The hole is still there for every
later program. It meets the blocking bar: a check can pass while a real difference is hidden. The fix is one
line, and the lock change is being made anyway, so **close it in the same lock change.**

**Smallest fix** (in the corrected diff): `normalize` keeps an extension's module when it is the library's
(its name is not ASCII, as every ביבליאָטעק module is: `_גיך`, `_אָביעקטיװ_צע`), as `(extension in the
library):`. SDK modules and the app's own still print `(extension):` as before, so no SDK-versus-SDK
alignment changes. I also tried keeping every module. That changed cli `TextStatistics:45` (a WITNESS-DISPATCH
row) for no gain, and the self-test kills it too (M17). Effect on the five apps (each run on kept SILs, then
through `check.sh`):

| App | Without the list edits | With them (corrected diff) |
|---|---|---|
| cli | UNLISTED TextStatistics:44 (marked `only converted to closures`); CHANGED :72 (row text `(extension in the library):`) | PASS, 14/14 listed (new KEYPATH-AS-FUNCTION entry :44; row of :72 reworded) |
| swiftui | PASS 3/3, unchanged | PASS 3/3 |
| charts | CHANGED :74 and :75 (row text only) | PASS 4/4 (rows reworded) |
| swiftdata | PASS 1/1, unchanged | PASS 1/1 |
| viewer | PASS 8/8, unchanged (its `(extension):` rows are SDK extensions) | PASS 8/8 |

The witness comparison (W09x.12, same `normalize`) is unchanged on all five apps: I ran it on the kept SILs
with both helpers, and each says "Mode C witnesses every requirement as Mode A does". A self-test case builds
the two-module pair (`fixtures/parity-rules/libext`). It fails on the helper before the fix (mutation M16)
and passes after.

### Notes (do not block)

- N1. A KEYPATH-AS-FUNCTION entry may list rows that have nothing to do with the key path. The guard checks
  the line's key paths, not the rows. On a marked line, another differing reference (a wrong wrapper called on
  the same line) could be listed under this kind, and only review would catch it. Other kinds work the same
  way, by review. The cheap tightening for a later lock change: every row of this kind must be the key
  path's own reference (`key path getter for …`, `….getter`, `#…`).
- N2. Conservative refusals, harmless: a key-path literal passed to an *escaping* function parameter is
  refused (no `[on_stack]`), and so is a `@Sendable`-typed one if Swift ever makes it escaping. A future app
  line of this shape fails loudly and does not pass silently.
- N3. Mutation survivors of the guard (table below) are equivalent mutants given what the compiler emits at
  `-Onone`, or are made redundant by the `$kp$` body check: M4, M5, M6, M7, M10, M11, M12. M12 (a line where
  one mode forms no key path at all) would let a line with a key path in Mode C and a plain closure in Mode A
  be marked. That is behaviourally harmless (no identity in either mode), but it is outside the ruling's words.
- N4 (part A). The reason column names the first obstacle in the order several-originals, tuple-label,
  own-name. swiftdata's `טיטל` is reported `tuple-label` (SampleData:5 `(טיטל: ״שטריקל, …)`), although
  swiftdata also declares `טיטל` itself (Book.title). That is true, but it is not the only reason.
- N5 (part A). Only property components are reported (the task's scope). A subscript component naming a
  wrapper subscript (`/[״װערטערבוך…].[k, געװײנטלעך: 0]`) would be another key path of the same kind. None is
  in the five apps.
- N6 (part A). charts `Models:112` `/.טיטל` is reported against `SwiftUI.Font.title`, a static property that a
  key path on an instance can never name. As the report says, this is an upper bound, and that is acceptable.
- N7. The trial's "LOCK fails" (22 problems in my run) is only the re-lock that the orchestrator still has to do.
  The runner's LOCK, LOCK-PINNED and LOCK-AFTER lines failed in every run here for that reason. They are not
  counted.

## 1. Part B: is the ruling's premise true?

For a key-path literal that the compiler converts to a function, yes. I wrote programs of my own (an
`extension Array { var size }` stands in for the wrapper). In all of them the closure is the compiler's
`implicit closure` with a capture named `$kp$`. Its body only does `swift_getAtKeyPath(root, $kp$)`, so the
key-path object is reachable from nothing but that read. The read gives the wrapper's value, which is the
original's value (the wrapper's body), at `-Onone` and at `-O` (the lane's R7). Cases:

| Line (A / C) | Which overload, which mode | Guard |
|---|---|---|
| `ov(\.count)` with `ov(_: ([Int]) -> Int)` and `ov(_: KeyPath<[Int], Int>)` | both modes pick the **KeyPath** overload (prints `kp` in both) | REFUSED (apply of the KeyPath) |
| `sendable(\.count)`, `@Sendable ([Int]) -> Int` | converted in both | marked, LISTED (right) |
| `esc(\.count)`, `@escaping` | converted, closure escapes | REFUSED (conservative, N2) |
| `gen(\[Int].count)`, `func gen<T>(_: T)` | T = KeyPath, a value; prints `\Array<Int>.count` / `\Array<Int>.size` | REFUSED |
| `a.sorted(using: KeyPathComparator(\.count))` | a value | REFUSED |
| `a.map(\.self)` | no wrapper, no difference | (not a differing line) |
| SwiftUI `ForEach(_, id: \.x)` | `id:` is `KeyPath<…>`: a value | refused by the same rule as `ov`/`gen` |

Overloads: the choice depends only on the parameter types, which are the same in both modes. A function and
a KeyPath overload side by side give the KeyPath one in both modes. Since the guard needs closure-only key
paths in **both** modes, a mode that picked the other overload would be refused anyway.

Values on a line listed as KEYPATH-AS-FUNCTION (each line differs, each is listed, the list written by my
harness):

| Attack | Proposed patch | Corrected |
|---|---|---|
| `let` then explicit closure `{ $0[keyPath: kp] }` | REFUSED | REFUSED |
| passed to `KeyPath<…>` parameter | REFUSED | REFUSED |
| `==` | REFUSED | REFUSED |
| `appending(path:)` | REFUSED | REFUSED |
| dictionary key `[\[Int].count: 1]` | REFUSED | REFUSED |
| returned as `KeyPath` | REFUSED | REFUSED |
| two key paths on one line, one converted and one a value | REFUSED | REFUSED |
| only Mode C forms a value (`a.map(\.size) + k(\.size)` against `a.map(\.count)`) | REFUSED | REFUSED |
| `let` captured by `??` (transparent autoclosure, inlined) | REFUSED | REFUSED |
| unapplied method on a key-path literal `(\[Int].count).tag` (curry thunk) | REFUSED | REFUSED |
| **`let` captured by a non-transparent `@autoclosure`, printed** | **LISTED (F1)** | REFUSED |

## 2. Runs (part B), `NO_COLOR=1 GIKH_MODE_A_DIR=<main>/.mode-a scripts/check.sh --only <ID>`

| Check | Proposed patch | Corrected (proposed + review delta) |
|---|---|---|
| W09.14 | PASS | PASS (3 new expectations, 1 new case) |
| W09c.11 | PASS: 4/4 listed (FORWARDED-AUTOCLOSURE 1, KEYPATH-AS-FUNCTION 4, WITNESS-DISPATCH 18), 0 stale | PASS: the same |
| W09a.11 | (lane trial: PASS 13/13) | PASS: 14/14 (KEYPATH-AS-FUNCTION 4 new: TextStatistics:44) |
| W09b.11 | (lane trial: PASS) | PASS 3/3 |
| W09d.11 | (lane trial: PASS) | PASS 1/1 |
| W09e.11 | (lane trial: PASS) | PASS 8/8 |

The runner's LOCK lines fail while the files are not in the manifest. That is expected and not counted (N7).
At the end `jj restore scripts` was run, and `jj diff --stat Tests scripts` is empty.

## 3. Mutations of the guard (self-test W09.14 of the corrected change; scratch copies of `scripts/examples`)

| Mutant | Result |
|---|---|
| M1 both modes → Mode C only | KILLED |
| M2 both modes → Mode A only | KILLED |
| M3 every line with a `keypath` instruction marked | KILLED |
| M4 value uses ignored (closure count kept) | survived: equivalent; one `keypath` instruction with a thunk and a value use cannot be written at -Onone |
| M5 closure count ignored | survived: only an unused key path (no thunk, no value use) is marked additionally |
| M6 `[on_stack]` not required | survived: an escaping `$kp$` thunk is just as harmless (N2) |
| M7 `implicit closure` name not required | survived: redundant with the `$kp$` body check |
| M8 the thunk's body not checked (= the patch as proposed) | KILLED (fixture line 7) |
| M9 an `apply` counts as reference counting | KILLED |
| M10 other uses of `$kp$` in the thunk accepted | survived: the compiler's thunk has none; defence in depth |
| M11 any `mark_dependence` accepted | survived: no source shape found that makes a foreign one on the key path |
| M12 a line where one mode has no key path marked | survived (N3) |
| M13 `verdict` never refuses | KILLED |
| M14 `read_closure_only` marks every differing line | KILLED |
| M15 the mark is not printed | KILLED (the needle was weak: `key paths: only converted to closures` also occurs in the REFUSED message; it is now `\n    key paths: …`) |
| M16 the extension module erased again (F2) | KILLED |
| M17 every extension module kept | KILLED |

With the patch as proposed, M1, M2 and M15 also survived: the self-test had no line where only one mode forms
a value, and its needle matched the REFUSED text. The corrected diff fixes both.

## 4. Part A: the key-path report

Five apps, `gikh to-hybrid Examples/<app>/Sources -o … --key-path-report …` (workspace head):

| App | Rows | Rows (file, line, column, reason, english, yiddish) |
|---|---|---|
| cli | 1 | TextStatistics 44 50 own-name count צאָל |
| swiftui | 0 | |
| charts | 2 | Models 112 86 own-name title טיטל; WeatherStore 74 110 own-name count צאָל |
| swiftdata | 3 | LibraryFilter 61 52, 62 113; LibraryStore 16 116: tuple-label title טיטל |
| viewer | 0 | |

These are the lane's numbers. Completeness: I listed every key-path literal in each app's Mode C (the output
of `parity.sh`) and looked up every component that stays Yiddish in `bibliotek/manifest.yaml` as a `kind: var`.
- Vars: only `צאָל` (Array/Collection/Set/String.count) and `טיטל` (SwiftUI.Font.title).
- Not vars: נאָמען, קאָליר, טעמפּעראַטור, רעגנפֿאַל, זונשײַן־שעהען, באַדינג, אָפּשאַצונג, זײַט־צאָל, מחבר,
  ביכער, קינדער.
- English in Mode C: `isWhitespace`, `isNewline`, `dismiss`, `modelContext`, `undoManager`, `layoutDirection`,
  `offset`, `self`.

So the report lists every component that should be listed, and nothing besides. The 4 rows that name own
members (charts:112, the three in swiftdata) cannot name a wrapper; as an upper bound that is acceptable (N6).
The reasons are right (N4). No rule restores English names: the new branch only fills
`plan.keyPathWrappers`, and `ModeCWriter` reports only tokens no rule rewrote.

Mode C and fallback reports are unchanged. I built `gikh` from the sources of the base (`pypluzsx-`,
confirmed: it refuses `--key-path-report`) and ran `to-hybrid` on the five apps. Its Mode C directories
(`diff -r`) and `--fallback-report` files (`cmp`) are identical to the head's for all five apps (fallback rows:
cli 33, swiftui 44, charts 36, swiftdata 76, viewer 25).

## 5. Part A: tests

`swift test` (whole, workspace head, scripts restored): **1329 tests in 190 suites passed**, none failing
(823 s). That is the lane's number.

Mutations of the implementation (`swift test --filter T0169`, each restored with `jj restore Sources`):

| Mutant | Result |
|---|---|
| I1 the report branch never records (`if false { plan.keyPathWrappers[…] = … }`) | KILLED (5 issues) |
| I2 the reason never `tuple-label` | KILLED (`aTupleLabelOfTheTargetIsReported`) |
| I3 only the first component of a path reported | KILLED (`everyComponentOfAPathIsLookedAt`) |
| I4 `ModeCWriter` reports a token another rule rewrote (drops `plan.rewrites[index] == nil`) | survived: no test has another rule rewrite a key-path component. The guard only matters for a token that both the key-path rule left alone and an earlier-merged rule rewrote. In the five apps' reports no row is English (the `english`/`yiddish` columns above), so it changes nothing today. Note, not blocking. |


## Corrected diff (apply with `git apply` on top of `evidence/W09/0169-proposed-lock-change/0169-lock-change.patch`)

Checked: proposed patch + this delta reproduce the tree that passed every run in §2.

~~~diff
--- a/scripts/examples/fixtures/parity-rules/keypath/a/Main.swift
+++ b/scripts/examples/fixtures/parity-rules/keypath/a/Main.swift
@@ -1,5 +1,10 @@
-// Mode A of a made-up app (task 0169): line 4 passes a key-path literal as a function, line 5 forms a key path value.
+// Mode A of a made-up app (task 0169): line 4 passes a key-path literal as a function, line 5 forms a key path value, line 7 captures one in an autoclosure; on line 9 only Mode C, on line 10 only Mode A forms a value as well.
 extension Array { var size: Int { count } }
 let xs = [1, 2, 3]
 func lengths(_ all: [[Int]]) -> [Int] { all.map(\.count) }
 func path() -> KeyPath<[Int], Int> { \.count }
+@inline(never) func show(_ s: @autoclosure () -> String) -> String { s() }
+func shown() -> String { let kp = \[Int].count; return show("\(kp)") }
+func k(_ p: KeyPath<[Int], Int>) -> [Int] { [] }
+func onlyC(_ a: [[Int]]) -> [Int] { a.map(\.count) }
+func onlyA(_ a: [[Int]]) -> [Int] { a.map(\.count) + k(\.count) }
--- a/scripts/examples/fixtures/parity-rules/keypath/c/Main.swift
+++ b/scripts/examples/fixtures/parity-rules/keypath/c/Main.swift
@@ -3,3 +3,8 @@
 let xs = [1, 2, 3]
 func lengths(_ all: [[Int]]) -> [Int] { all.map(\.size) }
 func path() -> KeyPath<[Int], Int> { \.size }
+@inline(never) func show(_ s: @autoclosure () -> String) -> String { s() }
+func shown() -> String { let kp = \[Int].size; return show("\(kp)") }
+func k(_ p: KeyPath<[Int], Int>) -> [Int] { [] }
+func onlyC(_ a: [[Int]]) -> [Int] { a.map(\.size) + k(\.size) }
+func onlyA(_ a: [[Int]]) -> [Int] { a.map(\.size) }
--- a/scripts/examples/fixtures/parity-rules/libext/a/Main.swift
+++ b/scripts/examples/fixtures/parity-rules/libext/a/Main.swift
@@ -0,0 +1,3 @@
+// Mode A (review of task 0169): an own `count` and a key path VALUE to the standard library's `Collection.count`.
+struct W { let count: Int }
+func f() -> String { let k = \Substring.count; return "\(k)" }
--- a/scripts/examples/fixtures/parity-rules/libext/c/Main.swift
+++ b/scripts/examples/fixtures/parity-rules/libext/c/Main.swift
@@ -0,0 +1,3 @@
+import ליב  // Mode C: the own member is `צאָל`, so `צאָל` and `count` are one class; the key path is the library's.
+struct W { let צאָל: Int }
+func f() -> String { let k = \Substring.צאָל; return "\(k)" }
--- a/scripts/examples/fixtures/parity-rules/libext/lib/L.swift
+++ b/scripts/examples/fixtures/parity-rules/libext/lib/L.swift
@@ -0,0 +1,2 @@
+// The library of the made-up app (review of task 0169): an extension member named in Yiddish, as ביבליאָטעק has.
+extension Collection { @_transparent public var צאָל: Int { count } }
--- a/scripts/examples/fixtures/parity-rules/lists/keypath.txt
+++ b/scripts/examples/fixtures/parity-rules/lists/keypath.txt
@@ -1,5 +1,6 @@
-# Task 0169: both lines of fixtures/parity-rules/keypath listed as KEYPATH-AS-FUNCTION. Main:4 passes the key
-# path as a function and is LISTED; Main:5 forms a KeyPath value and must be REFUSED.
+# Task 0169: the lines of fixtures/parity-rules/keypath listed as KEYPATH-AS-FUNCTION. Main:4 passes the key
+# path as a function and is LISTED; Main:5, 7, 9 and 10 form a KeyPath value (7 in an autoclosure, 9 in Mode C only,
+# 10 in Mode A only) and must be REFUSED.
 at: Main:4
 text: func lengths(_ all: [[Int]]) -> [Int] { all.map(\.count) }
 A: KEYPATH-AS-FUNCTION: #Array.count
@@ -17,3 +18,39 @@
 C: KEYPATH-AS-FUNCTION: (extension):Swift.Array.size.getter : Swift.Int
 C: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Array.size : Swift.Int : [Swift.Int]
 reason: planted (self-test): the key path is a value; the kind must be refused here
+
+at: Main:7
+text: func shown() -> String { let kp = \[Int].count; return show("\(kp)") }
+A: KEYPATH-AS-FUNCTION: #Array.count
+A: KEYPATH-AS-FUNCTION: Swift.Array.count.getter : Swift.Int
+A: KEYPATH-AS-FUNCTION: key path getter for Swift.Array.count : Swift.Int : [Swift.Int]
+C: KEYPATH-AS-FUNCTION: (extension):Swift.Array.size.getter : Swift.Int
+C: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Array.size : Swift.Int : [Swift.Int]
+reason: planted (self-test, review of 0169): the key path is a value captured by an autoclosure (also an `implicit closure`), which prints it; the kind must be refused here
+
+at: Main:9
+text: func onlyC(_ a: [[Int]]) -> [Int] { a.map(\.count) }
+A: KEYPATH-AS-FUNCTION: #Array.count
+A: KEYPATH-AS-FUNCTION: Swift.Array.count.getter : Swift.Int
+A: KEYPATH-AS-FUNCTION: key path getter for Swift.Array.count : Swift.Int : [Swift.Int]
+C: KEYPATH-AS-FUNCTION: (extension):Swift.Array.size.getter : Swift.Int
+C: KEYPATH-AS-FUNCTION: (extension):Swift.Array.size.getter : Swift.Int
+C: KEYPATH-AS-FUNCTION: App.k(Swift.KeyPath<[Swift.Int], Swift.Int>) -> [Swift.Int]
+C: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Array.size : Swift.Int : [Swift.Int]
+C: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Array.size : Swift.Int : [Swift.Int]
+C: KEYPATH-AS-FUNCTION: static Swift.Array.+ infix([A], [A]) -> [A]
+reason: planted (self-test, review of 0169): only Mode C forms a key path value (passed to a `KeyPath` parameter); the kind must be refused here
+
+at: Main:10
+text: func onlyA(_ a: [[Int]]) -> [Int] { a.map(\.count) + k(\.count) }
+A: KEYPATH-AS-FUNCTION: #Array.count
+A: KEYPATH-AS-FUNCTION: #Array.count
+A: KEYPATH-AS-FUNCTION: App.k(Swift.KeyPath<[Swift.Int], Swift.Int>) -> [Swift.Int]
+A: KEYPATH-AS-FUNCTION: Swift.Array.count.getter : Swift.Int
+A: KEYPATH-AS-FUNCTION: Swift.Array.count.getter : Swift.Int
+A: KEYPATH-AS-FUNCTION: key path getter for Swift.Array.count : Swift.Int : [Swift.Int]
+A: KEYPATH-AS-FUNCTION: key path getter for Swift.Array.count : Swift.Int : [Swift.Int]
+A: KEYPATH-AS-FUNCTION: static Swift.Array.+ infix([A], [A]) -> [A]
+C: KEYPATH-AS-FUNCTION: (extension):Swift.Array.size.getter : Swift.Int
+C: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Array.size : Swift.Int : [Swift.Int]
+reason: planted (self-test, review of 0169): only Mode A forms a key path value (passed to a `KeyPath` parameter); the kind must be refused here
--- a/scripts/examples/known-differences/charts.txt
+++ b/scripts/examples/known-differences/charts.txt
@@ -32,11 +32,11 @@
 text: let counts = Dictionary(grouping: readings(for: city), by: \.condition).mapValues(\.count)
 A: KEYPATH-AS-FUNCTION: Swift.Array.count.getter : Swift.Int
 A: KEYPATH-AS-FUNCTION: key path getter for Swift.Array.count : Swift.Int : [App.WeatherReading]
-C: KEYPATH-AS-FUNCTION: (extension):Swift.Array.count.getter : Swift.Int
-C: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Array.count : Swift.Int : [App.WeatherReading]
+C: KEYPATH-AS-FUNCTION: (extension in the library):Swift.Array.count.getter : Swift.Int
+C: KEYPATH-AS-FUNCTION: key path getter for (extension in the library):Swift.Array.count : Swift.Int : [App.WeatherReading]
 reason: `.מאַפּירן־װערטן(/.צאָל)`: the key-path literal is the argument of `mapValues`'s function-typed parameter, so the compiler converts it to a closure and no KeyPath value is formed that the program could compare, hash or hand on. Mode C's key path is the wrapper's `Array.צאָל` (B→C cannot write `count`: charts declares a `צאָל` of its own, docs/b-to-c.md §4.17a, task 0169), Mode A's is `Array.count`. In the SIL of both modes the `keypath` on this line is used only by reference counting, a `mark_dependence` and one `partial_apply [on_stack]` of the compiler's implicit closure, which calls `swift_getAtKeyPath` (sil_parity.py checks it: `key paths: only converted to closures`). Reproduced (evidence/W09/0169-repro, R7, -Onone and -O): the same counts for 500 readings and for 0, 1 and 2; as values the two key paths are unequal, which is why plain KEYPATH stays unlisted. Task 0226 is meant to remove the entry (an index-store pass that writes `count`).
 
 at: WeatherStore:75
 text: return Condition.allCases.map { ConditionCount(condition: $0, count: counts[$0, default: 0]) }
-C: FORWARDED-AUTOCLOSURE: implicit closure #1 () -> B in (extension):Swift.Dictionary.subscript.getter : (_: A, געװײנטלעך: @autoclosure () -> B) -> B
+C: FORWARDED-AUTOCLOSURE: implicit closure #1 () -> B in (extension in the library):Swift.Dictionary.subscript.getter : (_: A, געװײנטלעך: @autoclosure () -> B) -> B
 reason: The wrapper subscript `subscript(_:געװײנטלעך:)` forwards its `@autoclosure` default with `self[key, default: defaultValue()]` (in `get`, `set` and, since task 0158, `_modify`), which makes a closure of its own that calls the app's; after inlining Mode C references it, Mode A does not. The original reached is the same (`Dictionary.subscript(_:default:)`, its getter). Reproduced (evidence/W09/0184-repro, R1): English and Yiddish give the same dictionary, the same reads and the same 2 calls of the default, once per missing key and never for a present one.
--- a/scripts/examples/known-differences/cli.txt
+++ b/scripts/examples/known-differences/cli.txt
@@ -86,6 +86,14 @@
 C: OPTIONAL: #Optional.some!enumelt
 reason: The original `String.init(data:encoding:)` is a failable initialiser; the wrapper returns its Optional result through a generic Optional in memory (init_enum_data_addr / inject_enum_addr / switch), Mode A uses it as a value. The same initialiser is called with the same arguments and its result is tested the same way; every reference of Mode A is on the line in Mode C too.
 
+at: TextStatistics:44
+text: let longestLength = words.map(\.count).max() ?? 0
+A: KEYPATH-AS-FUNCTION: (extension):Swift.Collection.count.getter : Swift.Int
+A: KEYPATH-AS-FUNCTION: key path getter for (extension):Swift.Collection.count : Swift.Int : Swift.Substring
+C: KEYPATH-AS-FUNCTION: (extension in the library):Swift.Collection.count.getter : Swift.Int
+C: KEYPATH-AS-FUNCTION: key path getter for (extension in the library):Swift.Collection.count : Swift.Int : Swift.Substring
+reason: `װערטער.מאַפּירן(/.צאָל)` on `[Substring]`: the key-path literal is the argument of `map`'s function-typed parameter, so it only becomes a closure (sil_parity.py: `key paths: only converted to closures`). Mode C's key path is the library's `Collection.צאָל`, Mode A's the standard library's `Collection.count` (B→C cannot write `count`: the cli declares a `צאָל` of its own, docs/b-to-c.md §4.17a, task 0169). Visible since the review of task 0169 made sil_parity.py tell the library's extensions from the SDK's. Task 0226 is meant to remove the entry.
+
 at: TextStatistics:45
 text: let longest = words.first { $0.count == longestLength }
 A: WITNESS-DISPATCH: (extension):Swift.Collection.count.getter : Swift.Int
@@ -97,5 +105,5 @@
 
 at: TextStatistics:72
 text: result[item, default: 0] += 1
-C: FORWARDED-AUTOCLOSURE: implicit closure #1 () -> B in (extension):Swift.Dictionary.subscript.modify : (_: A, געװײנטלעך: @autoclosure () -> B) -> B
+C: FORWARDED-AUTOCLOSURE: implicit closure #1 () -> B in (extension in the library):Swift.Dictionary.subscript.modify : (_: A, געװײנטלעך: @autoclosure () -> B) -> B
 reason: The wrapper subscript `subscript(_:געװײנטלעך:)` forwards its `@autoclosure` default with `self[key, default: defaultValue()]` (in `get`, `set` and, since task 0158, `_modify`), which makes a closure of its own that calls the app's; after inlining Mode C references it, Mode A does not. The original reached is the same (`Dictionary.subscript(_:default:)`, its `modify` accessor). Reproduced (evidence/W09/0184-repro, R1): English and Yiddish give the same dictionary, the same reads and the same 2 calls of the default, once per missing key and never for a present one.
--- a/scripts/examples/known_differences_selftest.py
+++ b/scripts/examples/known_differences_selftest.py
@@ -71,11 +71,11 @@
 work = tempfile.mkdtemp(prefix="gikh-0184-selftest.")
 try:
     sdk = subprocess.run(["xcrun", "--sdk", "macosx", "--show-sdk-path"], capture_output=True, text=True, check=True).stdout.strip()
-    def sil(src_dir, name):
+    def sil(src_dir, name, *extra):
         out = os.path.join(work, name + ".sil")
         cmd = ["xcrun", "swiftc", "-emit-sil", "-sdk", sdk, "-target", "arm64-apple-macosx27.0", "-swift-version", "6",
                "-module-name", "App", "-parse-as-library", "-g", "-Xllvm", "-sil-print-debuginfo", "-wmo",
-               "Main.swift", "-o", out]
+               "Main.swift", "-o", out] + list(extra)
         p = subprocess.run(cmd, cwd=src_dir, capture_output=True, text=True)
         if p.returncode:
             print("FAIL cannot compile %s: %s" % (src_dir, p.stderr.strip().split("\n")[0]))
@@ -112,10 +112,24 @@
            ["python3", "-I", SP, "resolution", os.path.join(P, "swap", "a"), sa, os.path.join(P, "swap", "c"), sc, rep, "1"], 1,
            ["one Yiddish name stands for several English names the app declares"])
     ka, kc = sil(os.path.join(P, "keypath", "a"), "KA"), sil(os.path.join(P, "keypath", "c"), "KC")
-    expect("task 0169: a key path passed as a function is marked and listable, a key path value is refused",
+    expect("task 0169: a key path passed as a function is marked and listable, a key path value is refused, also one an autoclosure captures or one that only one mode forms",
            ["python3", "-I", SP, "resolution", os.path.join(P, "keypath", "a"), ka, os.path.join(P, "keypath", "c"), kc, rep, "1",
             "--known", os.path.join(L, "keypath.txt")], 1,
-           ["key paths: only converted to closures", "LISTED Main:4:", "REFUSED Main:5:", "1 listed lines use a key path as a value"])
+           ["\n    key paths: only converted to closures", "LISTED Main:4:", "REFUSED Main:5:", "REFUSED Main:7:", "REFUSED Main:9:", "REFUSED Main:10:",
+            "4 listed lines use a key path as a value"])
+    # Review of task 0169: a key path to the library's extension member `Collection.צאָל` (a module named in Yiddish)
+    # is not the standard library's `Collection.count`, even where an own member joins the two names in one class.
+    lib = os.path.join(P, "libext", "lib")
+    p = subprocess.run(["xcrun", "swiftc", "-sdk", sdk, "-target", "arm64-apple-macosx27.0", "-swift-version", "6",
+                        "-emit-module", "-module-name", "ליב", "-parse-as-library", "L.swift",
+                        "-emit-module-path", os.path.join(work, "ליב.swiftmodule")], cwd=lib, capture_output=True, text=True)
+    if p.returncode:
+        print("FAIL cannot compile %s: %s" % (lib, p.stderr.strip().split("\n")[0]))
+        sys.exit(1)
+    la, lc = sil(os.path.join(P, "libext", "a"), "LA"), sil(os.path.join(P, "libext", "c"), "LC", "-I", work)
+    expect("review of 0169: a key path to the library's extension member is not the SDK's extension member of the same class",
+           ["python3", "-I", SP, "resolution", os.path.join(P, "libext", "a"), la, os.path.join(P, "libext", "c"), lc, rep, "1"], 1,
+           ["Main:3: differs", "Mode C only: key path getter for (extension in the library):Swift.Collection.count"])
     expect("--known is refused by the witness comparison", sp("witness", "c", c, "--known", os.path.join(L, "empty.txt")), 2,
            ["--known is read by the resolution comparison only"])
 finally:
--- a/scripts/examples/sil_parity.py
+++ b/scripts/examples/sil_parity.py
@@ -286,7 +286,10 @@
     text = THUNK_PREFIX.sub("", text)
     text = opaque_to_origin(text)
     text = re.sub(r" in _[0-9A-F]{32}", "", text)            # private discriminators (file hashes)
-    text = re.sub(r"\(extension in [^)]*\):", "(extension):", text)
+    # Review of task 0169: an extension of the library (a module named in Yiddish) is told from the SDK's.
+    # Erased, a key path or reference to the library's `Collection.צאָל` read as the standard library's
+    # `Collection.count` wherever an own member joins the two names in one class (cli TextStatistics:44).
+    text = re.sub(r"\(extension in ([^)]*)\):", lambda m: "(extension):" if m.group(1).isascii() else "(extension in the library):", text)
     return sub_idents(text, norm_ident)
 
 # ---- 2. SIL ------------------------------------------------------------------------------------
@@ -423,6 +426,31 @@
 FUNC_REF = re.compile(r"= function_ref @(\$s[0-9A-Za-z_$]+)")
 MARK_DEP_ON = re.compile(r"= mark_dependence (?:\[[a-z_]+\] )?%\d+ on (%\d+)")
 
+KP_CAPTURE = re.compile(r'^\s*debug_value (%\d+), let, name "\$kp\$"')
+GET_AT_KP = re.compile(r"^\s*(%\d+) = function_ref @swift_getAtKeyPath ")
+
+def keypath_thunk(sil, fname):
+    """The compiler's closure for a key-path literal passed as a function: its capture is the synthesized
+    `$kp$`, and it hands it only to swift_getAtKeyPath (and to reference counting). An autoclosure or a curry
+    thunk is an `implicit closure` too, and may capture a key path and use it as a value (review of 0169)."""
+    body = [l for l in sil.functions.get(fname, []) if not l.lstrip().startswith(("//", "bb"))]
+    caps = [m.group(1) for m in map(KP_CAPTURE.match, body) if m]
+    if len(caps) != 1:
+        return False
+    kp = re.compile(r"%s(?!\d)" % re.escape(caps[0]))
+    gets = {m.group(1) for m in map(GET_AT_KP.match, body) if m}
+    reads = 0
+    for l in body:
+        code = l.split(" //", 1)[0]
+        if not kp.search(code) or KP_CAPTURE.match(l) or RC_ONLY.match(l):
+            continue
+        a = re.match(r"^\s*(?:%\d+ = )?apply (%\d+)<", code)
+        if a and a.group(1) in gets:
+            reads += 1
+            continue
+        return False
+    return reads >= 1
+
 def keypaths_by_line(sil, app_stems):
     """Task 0169 (KEYPATH-AS-FUNCTION): per source line, [key-path instructions, those whose value is used
     otherwise than by the closure conversion]. A key-path literal written as the argument of a function-typed
@@ -458,7 +486,7 @@
                     continue   # the closure depends on the key path's lifetime; no use of its value
                 pa = ON_STACK_PA.search(ul)
                 fr = FUNC_REF.search(defs.get(pa.group(1), "")) if pa else None
-                if fr and demangled.get(fr.group(1), "").startswith("implicit closure #"):
+                if fr and demangled.get(fr.group(1), "").startswith("implicit closure #") and keypath_thunk(sil, fr.group(1)):
                     closures += 1
                     continue
                 value_use = True
~~~

## Verdict

Part A (the code to merge: `pypluzsx`, `wmskyonm`, `yynowpyk`) is right as it is. The report lists exactly the
key-path components it should in the five apps, Mode C and the fallback reports are unchanged, all 1329 tests
pass, and 3 of 4 implementation mutants are killed (the survivor is a note).

Part B (the lock change) needs two corrections before it is applied and re-locked. Both are in the diff above
and both are checked (§2, §3):
- F1: the guard must recognise the compiler's key-path closure by its body (`$kp$` only fed to
  `swift_getAtKeyPath`), not by the name `implicit closure`. As proposed, a key path value captured by an
  `@autoclosure` passes.
- F2: `sil_parity.py` must tell the library's extensions from the SDK's. As it stands, cli TextStatistics:44,
  and any key path value of that shape, passes unseen. With the fix, cli gets a KEYPATH-AS-FUNCTION entry
  for :44, and four rows in cli/charts are reworded.

The self-test also gains the one-mode-value lines and a stricter needle (M1, M2 and M15 survived the
proposed self-test).

Files to re-lock after applying the corrected patch: the 10 of the proposal, plus
`scripts/examples/known-differences/cli.txt` and the three new files under
`scripts/examples/fixtures/parity-rules/libext/`.

VERDICT: APPROVE WITH CHANGES
