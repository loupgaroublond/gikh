# Review 29 — lock change and tests for task 0175 (D-0133 / D-0137)

Independent review. Reviewer wrote none of the reviewed material.

## Plan

1. Read D-0115, D-0126, D-0131, D-0133, D-0137; review 28 ("Change 3"); the tests report (§11).
2. Q1: per changed locked test, classify each removed/changed assertion (pins removed behaviour vs. weakens).
3. Q2: map D-0133 points 1–6 and D-0137 (rule, choices 1–3, limits) to tests; note what is unpinned.
4. Q3: scratch copy; skeleton + lock patches + held tests: compile, red for the right reason; prototype: green; whole suite.
5. Q4: at least eight runnable probes for holes in the rule (English vs Mode C prints).
6. Q5: false refusals not named by the decisions.
7. Q6: mutation run (three of the authors', five own).

## Q3 — proof by running (scratch copy of the workspace, base `7b8b6c5b` + the lane's files)

- All five patches `patch -p1 --dry-run` clean on the workspace tree.
- Head + `0172-skeleton.diff` + the three lock patches + the five held suites activated:
  `swift build --build-tests -Xswiftc -warnings-as-errors` exit 0 (50 s).
  `swift test --skip-build --filter 'T0172_|T0163_'`: **83 tests, 52 fail, 31 pass**, 214 issues, 9.5 s, no crash,
  no hang. The failing set is identical (by name) to the authors' `0172-red2-run.log`. The report's "53 fail,
  30 pass" counts the `Test run` line; the log itself has 52. Reasons sampled: the conversion is not refused
  (`.swift` written, status not 1, no diagnostic at the place), the rejected label still present, the facts not
  filled: the right reasons.
- Prototype instead of the skeleton (+ the rejected label taken out of `docs/b-to-c.md` in scratch, as the authors did):
  the same filter: **83 tests pass**.
- Whole suite on the prototype: **1184 tests in 166 suites, 31 fail, 111 issues**; failing suites only
  `T0156_1`, `T0156_2`, `T0157_1` to `_4`, `T0158_1` to `_3`. (The report says 32; same miscount.)

## Q1 — the lock change, assertion by assertion

**`W04Support.swift.patch`** — one more case in the exhaustive `switch` of `fp(_: BToCError)`; the fingerprint
carries the position and, when present, the conforming type. Nothing is weakened. It compiles only together
with the new error case, so it is applied with the implementation (or the skeleton).

**`T0163_1_OwnInitializerRuleB.swift.patch`** (four of six tests):

| Old test / assertion | What it pinned | After the patch | Judgement |
|---|---|---|---|
| `theCallAndTheOwnInitializerOfTheSameFileKeepTheSameLabels`: declaration and call both Yiddish OR both English | the conversion of a file with such an initializer (D-0126) | `theOwnInitializerWithTheEntrysLabelsIsRefused`: a conversion is an `Issue`, any error but `ownInitializerOnLibraryType` fails | removed by D-0133 points 1 and 2: legitimate. The position is not checked here (prefix only); `T0172_1` checks it exactly |
| `aSingleNameParameterKeepsItsNameAsTheInternalOne`: the same for `init(פאר: …)` | the inserted English label (D-0126) | `aSingleNameParameterIsRefusedToo` | removed by D-0133 point 2: legitimate |
| `cToBGivesBackTheModeBText`: round trip of the two sources above | round trip of a rewritten declaration | round trip of an own initializer with NO entry label beside the framework's call (two spellings) | the old inputs are now refused, so they cannot round-trip; the round trip of a rewritten call beside an own initializer is kept: legitimate, not weaker |
| `anOwnInitializerWithALabelTheEntryLacksChangesNothing` (n3): declaration Yiddish, own call Yiddish, the framework's call English | D-0126's "all labels" condition | `anOwnInitializerWithOneLabelOfTheEntryIsRefusedToo` | removed by D-0133 point 1 ("ANY label") and point 5 (n3 named): legitimate. "The framework's call beside an own initializer is still English" moved to `T0172_1.anOwnInitializerWithNoLabelOfAnEntryStays` |
| `withoutAnOwnInitializerTheRuleFires`, `aCalleeNameTheTargetDeclaresIsTheProgramsOwn` | controls | untouched | — |

**`T0163_2_OwnInitializerMeaning.swift.patch`** (three expectations): `other-label` (n3), `defaulted-parameter`
(n7) and `protocol-extension` (n5) change from `.printed(<the English>)` to `.refused("to-hybrid")`. n3 and n7 are
named in D-0133 point 5; n5 in D-0137 ("cost in locked tests"). All three still go through
`expectNeverSilentlyDifferent`, which builds and runs the English and fails on a Mode C program that prints
something else. Legitimate; the direction "never silently different" is not weakened anywhere. The three
"fail at the head" tests and the control are untouched.

**Is the silent wrong call of D-0126 left unguarded?** No. For the shapes the old tests covered (own initializer
in an extension of the type, same file / other file / without facts) the patched `T0163_2` still compares the
programs' output, and `T0172_2.theProgramsOfTask0163` now demands the refusal (exit 1, one diagnostic at
`file:line:column`, no `.swift`, no `.gikhmap`). A transpiler that converts such a file fails `T0163_1` (unit) and
`T0172_2` (tool); one that converts it wrongly also fails `T0163_2`.

**Could the patched tests pass with a silently wrong transpiler?** For the shapes the old tests guarded: no. For
shapes neither the old nor the new tests have: yes, see Q4 (ten silent programs with the prototype, which passes
all 83 tests). That is a finding on the rule, not on the patches: none of those shapes was guarded before.

Small points, no change asked: `.refused("to-hybrid")` in `T0163_2` means "any non-zero exit" (a crash would
pass); the exact refusal is pinned for the same-file, other-file and protocol-extension fixtures of T0163 by
`T0172_2`/`T0172_4`, for `other-label` and `defaulted-parameter` only through their twins
(`one-required-own-label`, `defaulted-specific`).

## Q2 — the new tests against the decisions

| Decision point | Pinned by | Not pinned |
|---|---|---|
| D-0133.1 error at the `init` keyword, new case | `T0172_1` (exact `TextPosition`, first of several), `T0172_2` (`file:line:column`) | — |
| D-0133.1 "ANY of whose labels" | `oneLabelOfAnEntryIsEnough`, n3 test; mutation R3 killed | — |
| D-0133.1 "of ANY such entry of that type" | — | **a label of a later entry only** (mutation R1 survives) |
| D-0133.1 exit 1, nothing written for that file, message with the remedy | `T0172_2` (status == 1, exactly one diagnostic, both phrases, no `.swift`, no `.gikhmap`; `transpile-for-build`, `compile`; other files still written) | — |
| D-0133.1 "`gikh verify` reports it too" | — | **no test; and the prototype does not do it** (below) |
| D-0133.2 rewriting, implicit-`.init` refusal and the label removed | `expectUntouched` (no `gikh_`), `anOwnTypeWithTheSameLabelsStaysAndSoDoesAnImplicitInit`, `theRejectedLabelIsInNoSourceAndNoDocument`, `T0172_3` q04/q09/r2 by running | — |
| D-0133.3 call forms kept | `T0172_6` (text and round trip only, not run) | a program that RUNS through `T.init(for: A.self, B.self)` (the authors' r4 crashes for another reason) |
| D-0133.4 alias, same file and by `library-alias` | `T0172_1` (4 tests), `T0172_2` alias-* (4 programs); facts bytes unchanged without aliases | alias forms of Q4 (h07, h10, h11) |
| D-0133.5 n3, n7, r3 refused | `T0172_1`, `T0172_2`, patched `T0163_1`/`T0163_2` | — |
| D-0133.6 limits | none (rightly: a limit is not pinned as wanted behaviour) | — |
| D-0137 rule: direct, inheriting own protocol, alias; message names the type | `T0172_5` (unit), `T0172_4` (programs, `naming:`) | conformance written `A & B` (mutation R5 survives); several conforming library types (R6 survives: the fixture has one variadic type) |
| D-0137 "without such a conformance left alone" | `T0172_5.withoutAConformance…`, `T0172_4` pe7 by running | — |
| D-0137 choice 1 payload | `expectRefused(conforming:)`, exact | — |
| D-0137 choice 2 `where` not read | `aConstrainedProtocolExtensionIsRefusedToo` | `where Self == <own type>` (pe12) only by its twin |
| D-0137 choice 3 `library-conformance` | scan, closed relation, order, read back, out of order refused | — |

Right programs are tested by RUNNING: `T0172_3` (7 programs) and `T0172_4` (pe6, pe7) build the English and the
Mode C and compare both with the expected text. Refusal tests check the position (the full path, line, column),
the exit status (== 1), the count of diagnostics (== 1) and that neither `.swift` nor `.gikhmap` of the file exists.

**`gikh verify`.** With the prototype: `gikh verify <copy of Tests/Fixtures/T0172/meaning/self-init/gikh>` prints
`verified 1 files: no problems`, exit 0, where `to-hybrid` refuses the same file at 8:6. `Verifier` converts with
`ModeCDictionaries(keywords:fallbacks:)`, without the manifest and the variadic table, so the rule cannot fire
there. The report's table (§3, "`verify` reports problem 8 at the declaration") is not what the prototype does.
An implementation copied from the prototype passes all 69 tests and misses D-0133 point 1's last sentence.

## Q4 — holes in the rule (prototype; one target, target facts on)

Probes: `evidence/W08/review-29/probes/<name>/a/Sources/Probe/` (English), run with `probe.sh.txt` (the authors'
harness: A→B, B→C, both compiled and run). Logs: `results-proto.log`, `results-head.log`. Calls in most probes:
`T(for:)`, `T.init(for:)`, implicit `.init(for:)`.

| Probe | Program | English | Mode C, prototype | Result |
|---|---|---|---|---|
| h01 | `extension Hashable where Self == T { init(for: Item.Type) }` (a LIBRARY protocol) | `1 2 3 done` | `1 2 3 own done` | **silent, reverse**: implicit `.init` reaches the program's, the English the framework's |
| h02 | `extension Identifiable where Self: Mem { init(for:) }`, T conforms to own `Mem` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h03 | `typealias MemAlias = Mem; extension T: MemAlias {}`; `extension Mem { init(for:) }` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h04 | `typealias Both = Mem & Tagged; extension T: Both {}` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h05 | `enum NS { protocol Mem; protocol Stored: Mem }`, `extension T: NS.Stored`, `extension NS.Mem { init(for:) }` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h07 | `class Base { typealias Setup = T }; class Derived: Base {}; extension Derived.Setup { init(for:) }` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h10 | `typealias Setup = (T); extension Setup { init(for:) }` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h11 | `typealias Tagged<X> = T; extension Tagged<Int> { init(for:) }` | `1 own 2 own 3 own` | `1 2 3 own` | **silent** |
| h13 | own `struct Screen { struct ModelConfiguration }`; `extension ModelConfiguration { init(for:) }`; `SwiftData.ModelConfiguration(for:)` | `1 own 2 own` | `1 2 own` | **silent** (also at the head) |
| h20 | the same with the own type declared in a function body | `1 own 2 own` | `1 2 own` | **silent** (also at the head) |
| h12 | alias and conformance inside `#if` | `1 own 2 own 3 own` | refused 11:6 | right (loud) |
| h19 | `extension Mem where Self: Hashable { init(for:) }`, T conforms | `1 own 2 own 3 own` | refused 8:6 | right (loud) |
| h18 | a generic parameter named `ModelConfiguration` | `1 own` | `1 own` | right |
| h16 | static factory named like the type, called by its bare name inside the extension | `1 own 2` | compile error | loud (a valid program that does not compile; not this rule) |
| h15 | own protocol requirement with the variadic shape, `Self.init` in a protocol extension | `1` | compile error (witness labels) | loud (not this rule) |
| h14 | `extension Optional where Wrapped == T { init(for:) }` | `1 own 2 own 3 own` | compile error: `Wrapped` is written `״אײַנגעוויקלט` | loud; another defect (a library type's generic parameter name is translated) |
| h17 | `class Sub: ModelContainer` | does not compile (non-open) | — | no hole |
| h06, h08, h09 | extension through an alias of a generic own type, an alias in a protocol extension, an inferred associated type | do not compile in English | — | no hole |

Ten silent programs. Why, from the prototype's text:
- **Library protocols (h01, h02):** the protocol branch looks only at protocols for which a conformance of T is
  written in the target. The authors list this as a limit to document (§11.7.5); D-0137's limits do not have it.
- **Protocol aliases and compositions (h03, h04):** the conformance is recorded under the alias's name; aliases
  of protocols are not followed. h03 is in the authors' list of limits, h04 is not; neither is in D-0137.
- **Nested protocols (h05):** `ConformanceCollector` keys a protocol declaration by its bare name (`Stored`) and
  a conformance by the name as written (`NS.Stored`); the inheritance edge is never found.
- **Alias forms (h07, h10, h11):** `dottedName` gives nil for a parenthesised type and for generic arguments,
  and a nested alias is known only under the path of the type that declares it.
- **A name the target declares (h13, h20):** `extension T` is taken for an own type as soon as ANY declaration of
  the target (nested, or local to a function) has T's name, while the module-qualified call form
  `M.T(for:)` is still rewritten. Present at the head too; the refusal inherits it.
At the head h01 to h11 do not compile only because my probes have an implicit `.init` line, which the head
refuses by labels; without that line they are the silent case the authors show for pe2.

## Q5 — false refusals the decisions do not name

| Probe | Program | English | Prototype |
|---|---|---|---|
| f1 | `private typealias Setup = ModelConfiguration` in one file; `private struct Setup` with `extension Setup { init(for n: Int) }` in another | `3 true` | refused at `main.gikh:3:6` |
| f2 | `private protocol Makeable` that T conforms to in one file; another `private protocol Makeable` with `extension Makeable { init(for n: Int) }` in another | `0 true` | refused at `main.gikh:4:6`, naming `ModelConfiguration` |

Both facts (`library-alias`, `library-conformance`) are keyed by a bare name for the whole target, so a
file-private declaration of the same name in another file is taken for the alias or the protocol. Loud, with a
remedy; rare. Not named in D-0133 or D-0137. No other undeclared false refusal found (f3, an own protocol with
`init(version:)` and only own conforming types beside a `Schema` call, is not refused).

## Q6 — mutations (prototype, `swift test --filter 'T0172_|T0163_'`; `evidence/W08/review-29/mutations.log`)

| Mutation | Result |
|---|---|
| A-M1 (authors') inherited protocols not followed | killed, 3 tests |
| A-M3 (authors') protocol branch: every initializer shares | killed, 3 tests |
| A-M8 (authors') a declared name still counts as the library type | killed, 1 test |
| R1 labels of the FIRST entry of the type only | **survives** |
| R2 labels of the entries of any type | killed, 2 tests |
| R3 only the first parameter looked at | killed, 4 tests |
| R4 the last refused initializer reported | killed, 2 tests |
| R5 `A & B` in a conformance clause not looked into | **survives** |
| R6 only the first conforming library type considered | **survives** (needs a second variadic type in the fixture) |
| R7 an `override`/`required` initializer skipped | survives; equivalent in practice (neither modifier is legal in such an extension) |

The three of the authors' that I repeated are killed as reported. With the proposed file below, R1 and R5 are
killed (rerun: `aLabelOfALaterEntryIsEnough`, `theConformanceWrittenAsAComposition` fail under them).

## Verdict on the lock change and the tests

The three lock patches are legitimate as they stand: every removed or changed assertion pins behaviour that
D-0133 or D-0137 removes by name, and nothing the old tests guarded is left unguarded.

**Must-fix (tests):**
1. D-0133 point 1, "`gikh verify` reports it too", is pinned by no test and the prototype does not do it. Either
   lock a test for it or take the sentence out by a decision. Proposed:
   `evidence/W08/review-29/proposed/T0172_7_ReviewAdditions.swift.txt`, test `verifyReportsTheDeclaration`
   (red on the prototype, as it must be; its control passes). Not validated green: I did not implement it.

**Should-fix (tests):**
2. The same proposed file, `aLabelOfALaterEntryIsEnough` and `theConformanceWrittenAsAComposition` (green on the
   prototype, red at head + skeleton by construction, kill R1 and R5).
3. If the file is taken: `scripts/test-counts/T0172` 69 → 72 and `0172-tests-before-lock.sha256` gains its line.
4. R6 stays open (a fixture with two variadic library types); `T0172_6` is text only.
5. The tests report's numbers: 52 fail / 31 pass (not 53 / 30) and 31 failing in the whole suite (not 32).

No change is asked of the three patch files or of the authors' 69 tests.

## Findings on the RULE (separate from the verdict; for a decision before task 0175 is implemented)

- **Must-fix, silent:** h02, h03, h04, h05, h07, h10, h11 (the English reaches the program's initializer, Mode C
  the framework's) and h01 (the reverse, at an implicit `.init`). D-0137 names none of them as a limit; the
  authors' §11.7.5 proposes h01/h02/h03 as limits, which is the orchestrator's to accept or not.
- **Must-fix, silent, older than this rule:** h13, h20 (a declared name hides the library type from the rule
  while `M.T(…)` is still rewritten).
- **Should-fix, loud:** f1, f2 (file-private names collide in the two target facts).
- Directions that would close them without types (not prototyped): strip parentheses and generic arguments
  before resolving an alias; treat an extension whose last path component is a recorded alias's last component
  as that alias; follow typealiases of protocols and compositions; key nested protocols by their path at both
  ends; refuse an initializer with an entry label in an extension of ANY protocol the target does not declare;
  when a library type's name is also declared in the target, refuse instead of standing back.
- Outside the rule: h14 (`Wrapped` of `Optional` translated in a `where` clause) and h15/h16 (valid programs
  that do not compile in Mode C).

## Not done

- No macro probe (an initializer added by a macro); conditional compilation only as `#if true` (h12).
- The proposed `verifyReportsTheDeclaration` is shown red, not green.
- The five example apps were not reconverted; the held tests were not run against `f185fcf9`'s rule file.
- `python3 -I scripts/testlock.py verify` in the workspace: only "not locked"/"uncommitted new file" lines (103)
  and one line about the lane's own commit `77da36fe4` ("changes test files together with non-test files").
- I ran `jj st` once in the workspace (it snapshots the working copy); no other jj command.
- No command was refused by the permission system; no unexplained failure; nothing under `evidence/spurious/`.

## Files (all new; nothing existing changed)

- `evidence/W08/review-29-0175-lock-change.md`
- `evidence/W08/review-29/proposed/T0172_7_ReviewAdditions.swift.txt`
- `evidence/W08/review-29/probes/` (h01 to h20, f1 to f3, `probe.sh.txt`, `results-proto.log`, `results-head.log`,
  `results-false-refusals.log`), `mutations.log`, `red-run.log`, `green-run.log`, `full-run-failures.log`
- Cleanup: the scratch copy's `.build` and the tool binaries are deleted; scratch 35 MB; no build directory in
  the workspace.

VERDICT: AGREE WITH CHANGES
