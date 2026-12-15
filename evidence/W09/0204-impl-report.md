# Task 0204 (and 0205, second half): implementation lane report

Workspace `.worktrees/t0204-tests`, on top of `vkqwwqvs` (the held tests and their evidence) and of
`mnkszspu` (the orchestrator's correction of one held test, see "The held tests"). Apple Swift 6.4.4.
No locked file was changed; nothing under `Tests/Fixtures/`, `scripts/`, `lexicon/` or `bibliotek/`.

## What changed

| File | Change |
|---|---|
| `Sources/GikhCore/ModeCUnwrappedLabels.swift` (new) | The rule of §4.18: for a member after a dot whose base name is English in Mode B, the labels of its call or compound name are written in English, class `untranslated`, unless the program can mean a declaration of its own. `LabelReadings`: the English of a Yiddish label as B→A reads it (compiled dictionaries 2 and 5, compiled lexicon, no project dictionary). |
| `Sources/GikhCore/ModeC.swift` | `ModeCDictionaries.labelReadings` (internal, nil by default: the rule then writes nothing). |
| `Sources/GikhCore/CompiledBibliotekData.swift` | `CompiledBibliotek.modeCDictionaries` sets the readings, so every command that converts B→C with the compiled data has the rule. |
| `Sources/GikhCore/ModeCWriter.swift` | The rule is merged last (§4.12): an earlier rule's token is kept. |
| `Sources/GikhCore/ModeCRequirements.swift` | §4.9 item 3 also for the compound name `T.init(X:…)`, `T<…>.init(…)`, `Self.init(…)`, and for the call `self.init(…)` inside an extension of T. |
| `Sources/GikhCore/ModeBParser.swift`, `docs/mode-b-lexer.md` | Task 0205 (F3): the doc comments on `NameUse` and `keywordSpelling`, and decision-record item 2: a reserved word as a label inside a compound name is a name. |
| `docs/b-to-c.md` | §3.1 (the stale last sentence replaced), §4.9 item 3, §4.9a (who reads `ownMembers`, `ownCases`), §4.11 (the row), §4.12, new §4.18 with its limits, §8.5. |

Mode B is unchanged: English→Yiddish was not touched (the orchestrator's tentative D-0159).

## The rule in short (§4.18 has the full text)

- **Where:** `x.f(a: …)`, `.f(a: …)`, `x.f(a:b:)` when `f` has only ASCII characters in Mode B.
  Not bare `f(a: …)`, `T(a: …)`, `T.init(a:)`.
- **Stands back** (labels stay Yiddish) when dictionary 2 has that Yiddish base name; the file
  declares a type of the name; the file (any depth: functions, enum cases with a payload) or the
  target (`own-member` lines of kind `func`) declares the name **with those labels** (a compound
  name: the same labels; a call: labels it could be a call of); or the target has an `own-case` of
  the name that no function of the name explains.
- **Row:** class `untranslated`, task = the manifest's `fallbackTasks` entry for `untranslated`
  (the manifest names none today, so the task field is empty), `english` the label, `yiddish` the
  Mode B label.

## The held tests

Activated by copying the four files of `Tests/Fixtures/T0204/held/` to `Tests/GikhCoreTests/` without
`.txt`; `cmp` of each copy with its original: identical. Committed alone (change `vzmytxot`).

**One held test was corrected by the orchestrator while I worked** (change `mnkszspu`, not mine):
`T0204_2.withoutTargetFactsToo` required a one-file memberwise program to compile under
`--no-target-facts`. It cannot by this repair: under the opt-out the facts are empty and §4.9 items 2
and 3 never apply, so the plain call `Item(id: 4, name: "d")` is refused at the base tool too. I
reported it and proposed either to give each file its own facts under the opt-out or to correct the
test; the test is now `control_withoutTargetFactsTheCompilerRefuses`. The opt-out is unchanged.
My copy is of the corrected file.

## Runs

- `swift build`: `Build complete!`. `swift build -Xswiftc -warnings-as-errors`: `Build complete!`.
- `swift test`, whole suite, the four files active (`evidence/W09/0204-impl-run.log` has the suite
  lines and the failing tests): **1181 tests in 169 suites; 21 tests fail, all in the seven
  `T0157_*`/`T0158_*` suites (red by design).** `T0204_1` (8 tests), `T0204_2` (5), `T0205_1` (14):
  all pass. Tail: `✘ Test run with 1181 tests in 169 suites failed after 224.338 seconds with 76 issues.`
  This is the run of the final tree. An earlier run of the tree before the last small change (a
  label with a word left in English, see "Probes") had the same counts (160.303 seconds).
  My first full run, with a wider rule, had two more failures; both are explained under the held
  tests and under choice 2, and neither was a spurious failure.
- `gikh verify Examples`: `verified 47 files: no problems`.
- **The apps' Mode C.** `gikh to-hybrid Examples/<app>/Sources -o <dir> --fallback-report <file>` and
  `gikh target-facts` for cli, swiftui, charts, swiftdata, viewer with the tool built at `vkqwwqvs`
  and with the tool after the change; `diff -r` of the two trees (Mode C, `.gikhmap`, report, facts):
  **no byte differs.** No label is restored in any app, and the facts are unchanged (no new line kind).
- **B→A.** `gikh to-english Examples/<app>/Sources` for the five apps, `diff -r` with the main
  checkout's `.mode-a/<app>/Sources`: identical, all five.
- `NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only W09x.10`: see "Checks".

## The orchestrator's points

- **Open choice 3** (an own member and a library member with the same name and labels in one
  target): the own one wins; the library's call keeps its Yiddish label and the compiler refuses
  it. Recorded as limit 1 of §4.18. Probe `q1` (first form) showed it for `advanced(by:)`,
  `merging(_:uniquingKeysWith:)` and an enum case `drop(while:)`: refused, loud.
- **Open choice 4** (the class): `untranslated`, the class dictionary 2 already has for a member
  that is not wrapped because a word is missing (`FallbackClass.untranslated`). `scripts/examples/fallbacks.py`
  knows the class and needs nothing: it demands that `untranslated` be 0, so an app that names such a
  member fails W09x.10, which is right (a missing symbol). Today it would fail for the same app
  anyway, on the member's base name (a Latin token without a row); with this change the label has
  its row and the base name still has none. **What the script would need to pass such an app is not
  a change to the script but a wrapper**; nothing is asked of it.
- **`self.init(id: …, name: …)` inside an extension's `init`**: falls out of the same change
  (`typePath` reads `self.init` as the enclosing type) and is done; probe `q3`.
- **The wider finding** (an unwrapped member whose base name has lexicon words, `prefix(while:)`):
  not taken on. What it would take: B→C cannot see it from the text, because base name and labels
  are both Yiddish and look like a wrapper's. It needs dictionary 2 to say which Yiddish signatures
  exist for a base name (it does: the entries), and then a rule "a member call whose Yiddish base
  name has dictionary-2 entries but none with these labels, and the target declares no such member"
  → write base name and labels in English from the manifest's `unwrapped:` list (which records the
  English signature of what was not wrapped) or from the label readings. The risk is the same as
  here (own members of other modules), and it also has to choose the English base name
  (`פּרעפֿיקס` → `prefix`), which the lexicon reading gives only when unambiguous. Probe `q4`
  shows today's behaviour, unchanged: refused, loud.

## "What a wrong implementation could still pass": each item

Probes are English programs in the job's temporary directory, run by a script: A→B, B→C with the
report, C→B and B→A compared byte for byte, the English program and Mode C (built as the tests build
it) compiled and run, outputs compared.

| Item of the tests report | Handled | How checked |
|---|---|---|
| A repair for exactly the base names of the tests | The rule has no list of names: any ASCII base name | probes `q1`: `merging(_:uniquingKeysWith:)`, `truncatingRemainder(dividingBy:)`, `prefix(upTo:)` (results below) |
| English for every label after any English base name; an own free function | Stands back by signature for members; bare calls are not touched at all, so an own free function keeps its labels | the held controls; probe `q5` |
| Subscripts, enum cases with payloads, `T(label:)`, `#selector`, key-path method components, macros | Subscripts, attributes, macro argument lists, key-path method components, bare `T(label:)`: not touched (as before). An enum case with a payload: an own one of the file stands back by its labels, one of another file by `own-case`; a library's unwrapped case with an English name gets its labels restored (member form) | probes `q1`, `q2`; `#selector` and macros: **not run** |
| A wrong column, `yiddish` text or class in the row | The row is made by the same code as every other rewrite (`ModeCPlan.rewrite` → `FallbackUse` from the token) | read in the probes' reports: column of the label, `yiddish` the Mode B label |
| `urls(for:in:)` only named | not called here either: its call needs `.documentDirectory`, the wider finding | **not run** |
| T0204_2: a defaulted property left out, a nested type, a typealias, a property other than `id` | A compound name names every property, so nothing is left out; nested type and another property: probe `q3`. A typealias of the type is not followed (as for the call, §4.9) | probe `q3` |
| T0205: another module, R1 (b) across files, `let`/`static` | not this task's code | not done |
| macOS only, warnings, `gikh compile` itself | | `gikh compile` **not run**; `-warnings-as-errors` build of the tool run |

Probe results are under "Probes" below.

## Choices for DECISIONS.md

1. **The repair is in B→C** (the orchestrator's tentative D-0159); Mode B keeps the Yiddish labels.
   I found no program for which this is unsound in the sense of a silent wrong meaning inside one
   target; the limits are loud (§4.18 limits) except limit 4's last sentence (another module).
2. **Member forms only.** A bare `f(a: …)`, `T(a: …)`, `T.init(a:)` of an English-standing name is
   not restored. Forced by a locked test: `T0145_2.withoutTheFactsTheSameSourceCompilesAndMeansSomethingElse`
   has `Holder(name: "n")` with `Holder` declared in another file under `--no-target-facts`; a
   bare-form restore made it stop compiling (seen in my first full run). So an unwrapped free
   function or an initializer of an unwrapped type stays refused, as today.
3. **No new facts line.** The cross-file knowledge is `own-member` (kind `func`, with labels) and
   `own-case` (names only). A new kind was not added because the held
   `T0205_1.theFactsFileHasBothKindsInOrderAndSorted` pins the list of kinds, and because the
   apps' facts then stay byte-identical. Its price is limit 4 (an `override`, a module-qualified
   free function, a nested type of another file, a payload case of another file beside a library
   member of the same name with other labels).
4. **"With those labels" for a call** means "labels the call could be a call of": parameters may
   be left out (defaults are not in the facts), a trailing closure stands for any parameter,
   several unlabelled arguments for one unlabelled parameter (variadic). It errs toward standing
   back, which is the behaviour before the rule.
5. **The English of a label** is B→A's reading without a project dictionary, only when certain
   (limit 5). A project dictionary is not passed to B→C today.
6. **Class `untranslated`, task from the manifest's `fallbackTasks`** (empty today). A fallback
   task for the class could be named in `bibliotek/config.yaml` when one exists; not done (it would
   regenerate the manifest).
7. **`self.init(…)` in an extension of a memberwise type** gets the English label (it fell out).
8. **The rule is off without the compiled data** (`ModeCDictionaries` built by hand, as `gikh verify`
   and most unit tests do): `labelReadings` is nil.

## Probes

Each: A→B, B→C with the report, C→B and B→A byte-exact (all were), the English program and Mode C
compiled and run.

| Probe | Program | Result |
|---|---|---|
| `q1b` | One file. `["a": 1].merging(["a": 2], uniquingKeysWith: …)`, the same with a trailing closure, `7.5.truncatingRemainder(dividingBy: 2)`, `3.advanced(by: 1)`, `[3, 1].drop(while: …)` inside an `if case`, `ys.partition(by: …)`, `suffix(from:)` inside a string interpolation, with the label on the next line, and as compound names in an array; beside own `Bag.partition(around:stable:)` (default left out), a variadic `Bag.merging(_:with:)`, a static `Bag.advanced(from:)`, `Bag.suffix(after:_:)` called with a trailing closure, and an own enum case `drop(first:)` in a pattern | same output; 9 rows of class `untranslated` (`uniquingKeysWith`, `dividingBy`, `by` ×2, `while`, `from` ×4), each at the label's column with the Mode B label; no row for an own label |
| `q1`, first forms | the same with own members that have the library's name AND labels (`advanced(by:)`, `merging(_:uniquingKeysWith:)`, an enum case `drop(while:)`, `suffix(from:_:)` with a parameter left out) | Mode C refused by the compiler at the library's calls (limit 1), nothing silent |
| `q2b` | Two files. Own `Bag.drop(first:extra:)` (called with and without the defaulted parameter, and as a compound name), a static `Bag.subdata(of:)` and an enum case `advanced(to:)` in one file; in the other the calls beside the library's `drop(while:)` and `Data.subdata(in:)` | same output; rows for `while` and `in` only; `target-facts` + `--target-facts` gives the same Mode C and report as the one command |
| `q2` | the same plus `3.advanced(by: 1)` | refused: the enum case `advanced(to:)` of the other file is an `own-case` without labels, so the rule stands back (limit 4, loud) |
| `q2b` under `--no-target-facts` | | the own members of the other file get English labels (`bag.drop(first: 1)`): the documented nature of the opt-out, loud |
| `q3` | `self.init(id: number, name: "n")` in an extension `init`, an extension `init` that delegates to another, `Outer.Inner.init(id:size:)` (nested), `Item.init(id:name:)` with a defaulted property, `Fail.init(errorDescription:code:)` of a `LocalizedError` (a renamed property other than `id`) | same output; every row class `requirement` |
| `q4` | `xs.prefix(while: …)` (the wider finding) | refused as before, unchanged |
| `q5b` | bare forms of English-standing own names: `zzFree(for: 1)`, `Zzz(for: 2)`, `Zzz.init(for: 3)`, `zzFree(for:)(4)` | same output, no row (not touched) |

**A label with a word left in English.** `q1` showed `uniquing־שליסלען־מיט` (English→Yiddish has no
word for `uniquing`) was not restored by my first version, which asked for a reading without any
issue. Fixed: a word that is already Latin inside the label stays (`uniquingKeysWith`); a Yiddish
word without an entry, or with several, still gives no reading.

## Checks

`NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only W09x.10`, each letter:

| Check | Result |
|---|---|
| W09a.10 | PASS |
| W09b.10 | PASS |
| W09c.10 | PASS |
| W09d.10 | PASS |
| W09e.10 | PASS |

Each run also prints `FAIL LOCK`, `FAIL LOCK-PINNED`, `FAIL LOCK-AFTER`; the log has exactly ten
problems: the nine files of these tasks `file is not locked` (the five under `Tests/Fixtures/T0204/`,
the four copies) and the known `commit ab3683480 changes test files together with non-test files`.
`python3 -I scripts/testlock.py verify` says the same. The checks were run with the tool before the
last small change; the apps' Mode C, reports and facts were compared again after it: no byte differs.

## Not verified

- `gikh compile` itself, an app build, the build plugin, GUI checks: not run (the apps' Mode C and
  facts are byte-identical, so their builds do not see the change).
- `#selector`, macro arguments, a library enum case without a wrapper: not run.
- Limit 4's silent case (an own member of ANOTHER MODULE with the name and labels of a library
  member of the same receiver): not constructed.
- A project dictionary that reads a label otherwise (limit 5): not constructed.
- The cost of `LabelReadings`: built once per process when the compiled dictionaries are asked for;
  `gikh to-hybrid` of a one-file program took 0.86 s with the change and 0.90 s before (one
  measurement each, not a benchmark).
- `scripts/test-counts/` has no file for these 27 tests (locked directory, the orchestrator's).
- No unexplained failure occurred; nothing went to `evidence/spurious/`.

## Clean-up

My scratch directory in the job's temporary directory (probes, logs, the base tool, the apps'
trees) is deleted. The workspace's `.build` is left in place.

VERDICT: DELIVERED (T0204_* 13 of 13 and T0205_1 14 of 14 pass; the suite is at its 21 red-by-design tests; the apps' Mode C, reports and facts unchanged; W09a–e.10 pass)
