# Task 0172 — tests author report: "B→C refuses the declaration"

Successor of tests-0171. Workspace `.worktrees/t0171-tests` at `7b8b6c5b`; nothing under `Sources/` changed.
Probes: `evidence/W08/0172-probes/` (programs, `probe.sh.txt`, `results-*.log`); the 0163 probes n0–n11 and the
0171 probes a1–a5, c1, m2, m3, m5 were rerun from where they are. Three tools: `f185` = the rule file of
`f185fcf9` (before `7e0039ee`), `head` = `7b8b6c5b`, `proto` = the candidate (`evidence/W08/0172-prototype.diff`).

## 1. Facts: the reviewer's findings, at the head and before `7e0039ee`

| Probe | Program | English | Mode C `f185` | Mode C head | Mode C candidate |
|---|---|---|---|---|---|
| q01 (F1) | `T.self.init(l:)`, own `init(l:)` in `extension T` | `1 own done` | right | **silent** `1 done` | refused at the declaration |
| q03 (F1) | `(T)(l:)`; `[T(l:)]` | `1 own 2 own 1 done` | `1 own 2 1 done` (**silent** at the bare call) | `1 2 own 1 done` (**silent** at `(T)(…)`) | refused |
| q10 (F1) | metatype value `kind.init(l:)`; alias call | `1 own 2 own done` | right | **silent** `1 2 done` | refused |
| q11 (F1) | own protocol `init(l:)` requirement, own initializer the witness | `1 own done` | right | **silent** `1 done` | refused |
| q07 (F2) | own `convenience init(for: Item.Type, note: String = "")` on `ModelContainer` | `1 own done` | **silent** `1 done` | **silent** `1 done` | refused |
| q04 (F3) | own `struct Box { init(for:) }`, `.init(for: 3)`; no SwiftData | `3 2` | right | does not compile (the rejected label) | right `3 2` |
| q09 (F3) | own struct beside the library type, implicit `.init(l:)` of the library type | `1 mine done` | right | does not compile | right |
| q05 (F5) | own initializers with a trailing closure / another type | compiles | (not run) | does not compile | refused |

So `7e0039ee` made q01, q10, q11 wrong that were right, fixed only the bare call of q03/n1, and broke q04/q09;
q07 was silent before and after. F1, F2, F3 are confirmed.

## 2. Facts: the candidate (prototype), by question

Diagnostic (all three commands go through the same B→C error):
`b/main.gikh:8:6: error: this initializer shares an argument label with a variadic initializer of the library
type it extends; Gikh cannot keep the meaning of calls to it: give it another label or make it a static factory
(docs/b-to-c.md §4.7)`; `to-hybrid` exits 1; the refused file gets no `.swift`/`.gikhmap`; the other files of the
directory are still written (as for every B→C error).

### 2a. Spellings of the extension

| Probe | Spelling | f185 | head | candidate |
|---|---|---|---|---|
| n1 | `extension T` | silent | right (bare call) | refused |
| n2 | `extension T` in another file | silent | right | refused (in `Ext.gikh`), also with `--no-target-facts` |
| s1 | `extension SwiftData.T` | (silent) | covered | refused |
| s2 | extension inside `#if`, initializer inside `#if` | — | — | refused |
| n6, a1, a3 | `typealias A = T; extension A`, same file | silent | silent | refused |
| a4 | alias of an alias, first written `M.T` | silent | silent | refused |
| a5 | alias nested in an own type, `extension Box.Setup`, same file | silent | silent | refused |
| a2 | alias in another file | silent | silent | refused WITH the facts (`library-alias`); **silent with `--no-target-facts`** |
| s3 | nested alias in another file | — | — | refused with the facts; **silent with `--no-target-facts`** |

The alias needs one fact when it is declared in another file than the extension: `library-alias⟶<dotted
name>⟶<namespace>`, written only for aliases of a library type that HAS a variadic initializer entry (so every
facts file of today is byte-identical; the five apps have none). Is it worth it: yes. It is ~95 lines (collector,
resolver, the facts line), it removes the only silent spelling inside the target, and the alternative (refusing
`extension <any declared name> { init(for:) }`) is F3 again. The prototype records aliases at file scope AND as
members of types (dotted path `Box.Setup`), so the predecessor's open point 1a (a5) is closed too. A local alias
cannot be extended. A generic alias is recorded by name like any other.

### 2b. "Sharing a label": ANY label of the initializer is a label of ANY variadic initializer entry of that type

Why exactly this: rule B rewrites a call only when all its labels are an entry's. An own initializer NONE of
whose labels is an entry's can never be the target of a rewritten call (a call to it writes one of its labels or
none), so it is untouched by the rule in every call form: right, and not refused. An own initializer with ONE
entry label may be reached by a call that leaves the others out (defaults, variadics, a trailing closure), which
the tool cannot rank without types: refused. "First label equal" and "all labels" both miss q07-like cases
(`init(_ x: Int = 0, for:)`; `init(for:note: = "")`).

| Probe | Own declaration | English | f185 / head | candidate |
|---|---|---|---|---|
| r1 | `init(named:)` on `ModelConfiguration` (no entry label) + the framework's call | `1 own 2 done` | right / right | right |
| n4 | static factory `make(isStoredInMemoryOnly:)` | `1 own 2 done` | right / right | right |
| r4 | unlabelled `init(_:)` and `static func make(for:)` on `ModelContainer` | `1 own 2 factory 3 4 done` | see §6 | not refused (see §6) |
| n10, n11 | own struct with the same labels (body / extension) | `1 2 cache done` | right / right | right |
| n5, pe3 | initializer in an extension of an own protocol, SAME parameter types as the framework's (or one more defaulted) | `1 done` | right / right | right |
| **pe2** | initializer in a protocol extension with a MORE SPECIFIC type (`init(for: Item.Type)` beside the variadic `init(for:…)`) | `1 own 2 own 3 own 4 own done` | **silent** `1 2 own 3 own 4 own` / does not compile (rejected label) | **silent** `1 2 3 own 4 own done`: see §3a |
| r2 | `extension Date { init(for:) }` (no variadic entry), own `Box` `.init(for:)` | `1 own 5 4 3 done` | right / **does not compile** (F3) | right |
| n0 | no own initializer | `1 done` | right / right | right |
| q07 | `init(for:note: = "")`, more specific type | `1 own done` | silent / silent | refused |
| n7 | `init(isStoredInMemoryOnly:strict: = false)`, same type | `1 done` | right / right | **refused (false refusal)** |
| n3 | `init(named:isStoredInMemoryOnly:)` (one entry label, one required own label) | `1 own 2 done` | right / right | **refused (false refusal)** |
| r3 | `convenience init(name:for:)` on `ModelContainer` | `1 own x 2 done` | right / right | **refused (false refusal)** |

n7 cannot be told from q07 without types, so it is refused under every sound rule. n3/r3 are the price of "any
label"; see choice A2 below.

### 2c. A requirement in the program's own protocol (review q11)

| Probe | Program | English | candidate |
|---|---|---|---|
| q11 | `protocol P { init(l: Bool) }`, `extension T: P {}`, own `init(l:)` | `1 own done` | refused at the own initializer: **loud** |
| q11c | the same WITHOUT an own initializer (the framework's defaulted initializer is the witness in English) | `1 done` | `1 done`, right: the witness in Mode C is the library's wrapper, which forwards to the same original |
| q11b | `protocol P { init(named:) }`, own `init(named:)` (no entry label) | `1 own done` | `1 own done`, right |

No silent case: once the own initializer with an entry label cannot exist, the only witness left is the library's.

### 2d. What stays undetectable (documented limits)

| Case | f185 | head | candidate |
|---|---|---|---|
| another GIKH module declares it (m2, m5 with the library as Gikh) | — | named forms right, implicit silent | **refused in that module's own conversion**: the limit is gone |
| an ENGLISH module declares `init(_:isStoredInMemoryOnly:)` (m5): `T(…)`, `T.init(…)`, `.init(…)` | `1 own 2 3`: silent at `T.init` and `.init` | `1 own 2 own 3`: silent at `.init` | as head IF the call forms of D-0131 item 1 are kept (choice A1), as f185 if rule B goes back to the bare call |
| an English module declares a member with labels of NO variadic entry (m3) | silent, all forms | silent, all forms | **unchanged, silent in all forms**: not rule B (the Yiddish label reaches the wrapper). Needs its own task |
| alias declared in another file, `--no-target-facts` (a2, s3) | silent | silent | silent (the explicit opt-out of D-0116) |
| alias declared in another module | not probed | | silent by reading: the target's sources do not show it |

### 2e. `--no-target-facts`

Confirmed: n2 and c1 (own initializer in another file than the call) are refused with `--no-target-facts`; the
declaring file refuses its own declaration from its own text. Only the cross-file alias needs the facts.

## 3. Choices for the orchestrator

**A. The candidate: refuse the declaration.** Sub-choices, recommended ones first:
- **A1 (recommended): keep D-0131 item 1's call forms** (`T.init(…)`, `M.T(…)`, the reference, `Self`/`self.init`
  in an extension, plus the alias) for rule B; remove only the own-initializer label rewriting, the implicit-`.init`
  refusal, the rejected label and `entriesWithOwnInitializer`. With no own initializer left that has an entry
  label, a call written with English labels has exactly the candidates of the English call, so these forms cannot
  be wrong, and they keep two things `f185` lacks: variadic calls through `T.init(for: A.self, B.self)` and
  `SwiftData.T(for: …)` compile (r4: compile errors with `f185`), and m5's `T.init(…)` stays right. No locked test
  pins these forms either way.
  **A1' (as the brief words it): rule B back to the bare call.** About 60 lines less; r4's lines 21 and 23 stop
  compiling (loud); m5's `T.init` becomes silent again against an English module.
- **A2 (not recommended, cheap to switch): refuse only when every label of the own initializer that is no entry's
  label belongs to a defaulted or variadic parameter.** Saves n3 and r3 (valid, right today). Hole: a required
  own-labelled parameter passed as a trailing closure (q05) or a generic one; loud in today's SDK (compile error
  with English labels at the call), silent only if a framework initializer with the entry labels took a trailing
  closure. One held test flips (`anOwnInitializerWithOneEntryLabelAndARequiredOwnLabelIsRefused`).
- The fact `library-alias` (2a): recommended. Without it a2/s3 are silent in the default mode.
- The error: a new case `BToCError.ownInitializerOnLibraryType(position:)`, position = the `init` keyword; the
  message must contain `another label` and `static factory`. With several refused initializers in a file the
  first in the text is reported. Per-file refusal as for every B→C error (the other files are still written, the
  command exits 1).

**B. Keep D-0131 and patch its holes** (the predecessor's 56 held tests under `Tests/Fixtures/T0171/held/`).

| | A (A1, any label, alias fact) | B (D-0131 + task 0167/0171 patches) |
|---|---|---|
| Silent cases left, inside the target, default mode | 1: pe2, a protocol extension (§3a; silent under B too wherever it compiles) | q01, q03 `(T)(…)`, q10 metatype, q11 protocol witness, q07; each new call form needs its own rule, and q10/q11 cannot be recognised from syntax at all |
| Silent with `--no-target-facts` | cross-file alias extension (a2, s3) | the same, plus the implicit `.init` across files (c1/p7) |
| Silent, other module | English module only: implicit `.init`, metatype (m5); m3 (own task) | Gikh AND English modules: implicit `.init` (B patches it by a refusal with false refusals), metatype etc.; m3 |
| Valid programs refused | an own initializer on `ModelContainer`/`Schema`/`ModelConfiguration` with one of their variadic labels (n7, n3, r3); remedy in the message | every implicit `.init` with the labels `for`, `version`, `configurations`, `migrationPlan`, `isStoredInMemoryOnly` when ANY own type of the target has such an initializer (q04, q09, r2: programs that never touch the library types), plus B's other-module refusal |
| Code (GikhCore rule file) | head 668 lines → 698 with the alias machinery (−95 rewriting/refusal-by-label, +125) ; without the alias fact ≈ 600 | head + predecessor's prototype: ≈ 760, and F1's forms still open |
| Target facts | one new line kind `library-alias`, absent unless such an alias exists | the same line kind (task 0167) |
| Lock changes | `W04Support.swift` +1 line; `T0163_1` 4 of 6 tests rewritten, `T0163_2` 2 of 8 expectations; the 6 fixture programs unchanged | `W04Support.swift` +1 line; none in T0163 |
| Fallback report / `gikh verify` (F4) | nothing written for a refused file; `verify` reports problem 8 at the declaration | the refused call is a `variadic` row unless patched |

**Recommendation: A, with A1, "any label", the alias fact.** It is the only one of the two with no silent case
found inside a target, it gives back q04/q09/r2, and its false refusals are confined to extensions of the three
library types, at the declaration, with the remedy in the message.

## 3a. Found after D-0133: an initializer given through a PROTOCOL extension (the review's remark; probes pe1 to pe3)

My earlier line "an initializer in a protocol extension: right" holds only for n5/pe3 (the framework's own
initializer takes the same arguments and wins in the English too). It is WRONG for pe2:

| Probe | Program | English | f185 | head | prototype (D-0133) |
|---|---|---|---|---|---|
| pe1 | `extension P { init(isStoredInMemoryOnly: Int) }`, `extension T: P {}`; `T(l: 1)`, `T.init(l: 1)`, `.init(l: 1)` | `1 own 2 own 3 own 4 done` | compile error (loud) | compile error | compile error (loud) |
| pe2 | `extension P { init(for kind: Item.Type) }`; `T(for:)`, `T.init(for:)`, `.init(for:)`, metatype | `1 own 2 own 3 own 4 own done` | **silent** at `T(…)` | compile error | **silent** at `T(…)` and `T.init(…)` |
| pe3 | `extension P where Self == T { init(for: Item.Type, note: String = "") }` | `1 done` | right | right | right |

So one silent case is left inside the target. D-0133 does not settle it; the prototype does not cover it; the
held test `T0172_4_ProtocolExtension` pins only the direction (never a program that builds and prints something
else) and is RED on the prototype. Choices, not prototyped (context limit):
1. **(recommended) Refuse it like the type extension:** an initializer with a label of a variadic initializer
   entry of ANY library type, in an extension of a protocol the PROGRAM declares (in this file from its text;
   in another file by a fact: the scan knows which declared names are protocols; `--no-target-facts` then
   leaves the cross-file case silent, like the alias). False refusals: pe3/n5 (the locked
   `T0163_2…anInitializerInAProtocolExtensionDoesNotTakeTheFrameworksCall` would then expect a refusal: one
   more lock change) and protocol extensions that never meet a library type; initializers in protocol
   extensions are rare.
2. Refuse only when the target also makes such a library type conform to that protocol (`extension T: P`):
   fewer false refusals, needs the conformances of all files as a fact, and misses a conformance through a
   second protocol (`protocol Q: P`, `extension T: Q`).
3. Document it as a limit in §4.7.
Not coverable by either: an extension of a LIBRARY protocol the type already conforms to
(`extension Hashable { init(for:) }`); a limit to document.

## 4. The tests (`Tests/Fixtures/T0172/held/`; activate by copying to `Tests/GikhCoreTests/` without `.txt`, with the lock changes)

| Suite (file) | Tests | At head + skeleton | Pins |
|---|---|---|---|
| `T0172_1_OwnInitializerRefused` | 18 | 10 red, 8 pass | the error and its position (the `init` keyword; first of several); spellings: `T`, `M.T`, umbrella, alias same file (before/after, `M.T`, alias of alias), nested alias (in a body, in an extension), alias through the facts; the scan (`libraryAliases`: file scope, nested, alias of alias; not a type without variadic entry, an own type, a local alias); the facts file line, last, read back; "any label" (5 shapes incl. q07) and the n3 shape in its own test; NOT refused and untouched: no entry label, unlabelled, static factory, own struct (body, extension, through facts) with an implicit `.init` beside it (F3), protocol extension, a library type without a variadic entry and its alias, a type nested in the extension, no variadic table; rule B's call and the round trip |
| `T0172_2_DeclarationRefused` (`T0172_2_Meaning`) | 17 | 17 red | `to-hybrid` exit 1, exactly one diagnostic at `<file>:<line>:<column>` with `another label` and `static factory`, no `.swift`/`.gikhmap` of the refused file, no rejected label: q01, q03, q10, q11, q07, r3, `M.T`, `#if`, alias same file / other file / nested / nested other file, the T0163 fixtures (n1, n2, n2 with `--no-target-facts`); other files still written; `transpile-for-build`; `compile`; the rejected label in no source or doc |
| `T0172_3_ValidProgramsCompile` (same file) | 7 | 3 red (F3), 4 pass | q04, q09, r2 convert, build and print the English output; r1, n4, q11b, q11c stay right |
| `T0172_4_ProtocolExtension` | 1 | pass (does not compile at head) | pe2: never silently different. **Red on the prototype** (§3a) |

Total 43 (`scripts/test-counts/T0172`). Fixtures: 20 programs under `Tests/Fixtures/T0172/meaning/`.

**What a wrong implementation could still pass:** a position pinned on these fixtures only; a message with the
two phrases and anything else; an alias rule that also takes local aliases other than in a function body (only
that one is pinned as not recorded); call forms of D-0131 item 1 dropped (A1 is pinned by no test: the unit
tests only pin the bare call; r4 could not serve, see §7); the meaning tests use `ModelConfiguration` and
`ModelContainer` only.

## 5. Lock changes (patches only, `evidence/W08/0172-proposed-lock-change/`)

- `W04Support.swift.patch`: one line in `fp(_: BToCError)`:
  `case .ownInitializerOnLibraryType(let p): return "ownInitializerOnLibraryType(\(fp(p)))"`.
- `T0163_1_OwnInitializerRuleB.swift.patch`: the two "same labels" tests become "is refused"
  (`theOwnInitializerWithTheEntrysLabelsIsRefused`, `aSingleNameParameterIsRefusedToo`); `cToBGivesBackTheModeBText`
  round-trips an own initializer with no entry label instead; `anOwnInitializerWithALabelTheEntryLacksChangesNothing`
  (n3) becomes `anOwnInitializerWithOneLabelOfTheEntryIsRefusedToo`; header reworded. Two tests untouched.
- `T0163_2_OwnInitializerMeaning.swift.patch`: `other-label` (n3) and `defaulted-parameter` (n7) expect
  `.refused("to-hybrid")` instead of the printed text; comments. The three "never silently different" tests,
  the control, `protocol-extension` and the report test are untouched. No fixture under `Tests/Fixtures/T0163/`
  changes (there are no Mode C goldens there).
- Under §3a choice 1 one more expectation of `T0163_2` changes (`protocol-extension`); not in the patch.

## 6. Runs (all in the scratch copy, commit `7b8b6c5b` + the files of this report)

- Red: head + API-only skeleton (`evidence/W08/0172-skeleton.diff`: the case never thrown, the fact never
  filled) + the three lock patches: `swift test --skip-build --filter 'T0172_|T0163_'`: 57 tests, 35 fail, 22 pass,
  7 s, no crash, no hang. `evidence/W08/0172-red-run.log`.
- Green: prototype + lock patches (+ the label removed from `docs/b-to-c.md` §4.7 in scratch): the same filter:
  57 tests, 1 fails: `T0172_4` (§3a). `evidence/W08/0172-green-new2-run.log`.
- Whole suite, prototype, before `T0172_4` was added: 1157 tests (1115 + 42); failures only in `T0156_1`,
  `T0156_2`, `T0157_1` to `_4`, `T0158_1` to `_3` (the other lanes' red at `7b8b6c5b`); nothing else red.
  `evidence/W08/0172-green-full-run.log`. Not rerun with `T0172_4` (it only adds its own red).
- Apps (`evidence/W08/0172-apps.txt`): charts 8 files, cli 7, swiftdata 10, swiftui 8, viewer 9; `diff -r` of
  Mode C, maps, fallback reports and logs: prototype against `f185`'s tool: empty; against the head's: empty;
  0 refusals.
- `python3 -I scripts/testlock.py verify`: only "not locked"/"uncommitted new file" for the new files of this
  lane and the predecessor's.

## 7. Observations outside the task

- r4 (`evidence/W08/0172-probes/r4`): a program with two `@Model` classes and an own unlabelled initializer on
  `ModelContainer` calling the variadic `self.init(for: kind, Other.self, configurations:)` CRASHES at run time
  in Mode C at head and with the prototype (`NSUnknownKeyException: The key '״זאַך' is not defined`), where the
  English runs; with `f185` its lines 21 and 23 (`T.init(for: A, B, …)`, `SwiftData.T(for: A, B, …)`) do not
  compile. Loud, not understood, not this rule by the look of it (a model class name); worth a task.
- `Double(n)` in an own extension of `Date` (`״טאָפּל(n)`) does not compile in Mode C at all three tools (first
  form of r2; loud).
- q11c: the framework's defaulted initializer witnesses an own protocol's `init(isStoredInMemoryOnly:)` in
  English; right in Mode C.

## 8. Not done

- §3a is found, pinned by direction only, not prototyped: the context budget was reached.
- A1's call forms are pinned by no test (see §4).
- No mutation run. The whole suite was not rerun after adding `T0172_4` and the pe fixture.
- The docs (`docs/b-to-c.md` §4.7, tooling) are not drafted; the implementer rewords §4.7 (a test checks the
  rejected label is gone from `Sources/` and `docs/`).
- No command refused by the permission system; no unexplained failure; nothing under `evidence/spurious/`.

## 9. Files added (nothing existing changed)

- `Tests/Fixtures/T0172/README.md`, `held/T0172_1_OwnInitializerRefused.swift.txt`, `held/T0172_2_Meaning.swift.txt`,
  `held/T0172_4_ProtocolExtension.swift.txt`, `meaning/<20 cases>/{english,gikh}`
- `scripts/test-counts/T0172` (43)
- `evidence/W08/0172-tests-report.md`, `0172-prototype.diff`, `0172-skeleton.diff`,
  `0172-proposed-lock-change/{W04Support,T0163_1_OwnInitializerRuleB,T0163_2_OwnInitializerMeaning}.swift.patch`,
  `0172-red-run.log`, `0172-green-new2-run.log`, `0172-green-full-run.log`, `0172-apps.txt`,
  `0172-tests-before-lock.sha256`, `0172-probes/` (20 programs, runners, `results-*.log`)

Cleanup: the scratch copy's `.build`, the tool binaries, the app conversions and the built probes are deleted.
Scratch 36 MB, workspace 32 MB.

## 10. Decision received after this report (amendment to D-0133) — NOT acted on: context limit reached

The orchestrator chose the NARROW variant for §3a, not choice 1: an initializer in an extension of a protocol,
any of whose labels is a label of a variadic initializer entry of a library type T, is refused at its `init`
keyword (same error case, message also names the conforming type, per-file) WHEN the target makes T conform to
that protocol: directly (`extension T: P`), through an own protocol inheriting from P, or with the extension
written on an alias of T. Without such a conformance it is left alone. Cross-file by a target fact in the style
of `library-alias`; `--no-target-facts` refuses the same-file case only (documented limit); another module:
documented limit. None of the five steps asked with it is started. Handover for a successor:

- Scratch `tests-0172/` (job tmp): `copy/` holds the PROTOTYPE sources with the held tests activated, the three
  lock patches applied and the fixtures; `proto-src/Sources` is a second copy of the prototype sources;
  `tools/ModeCFallbackContexts.{head,f185}.swift` and `tools/facts.patch`; `probes/` with `run.sh`
  (`run.sh <head|f185|proto> <case>…` expects `tools/gikh-<name>`; the binaries and `copy/.build` were deleted:
  rebuild `copy` (about 2 min), copy `.build/debug/gikh` to `tools/gikh-proto`; for `f185`/`head` swap the rule
  file, `swift build --product gikh`, copy). The workspace copy of all of it: `evidence/W08/0172-prototype.diff`.
- Where the rule goes: `ownVariadicInitializers(_:)` in the prototype's `ModeCFallbackContexts.swift` handles
  `extension <library type or alias>`; the new branch is `extension <own protocol>`: the labels to compare are
  the entry labels of every T the target makes conform to that protocol. Same file: collect
  `extension T: P` / `extension Alias: P` inheritance clauses (T by `extendedLibraryType`) and own
  `protocol Q: P` edges with a visitor like `AliasCollector`. Cross-file: a fact next to `libraryAliases` in
  `ModeCTargetFacts.swift` (suggestion: the CLOSED relation `library-conformance⟶<protocol>⟶<namespace>`, one
  line per own protocol and variadic-entry library type, so the per-file rule needs no graph walk).
- Probes to rerun and extend: `evidence/W08/0172-probes/pe1`, `pe2`, `pe3` (`results-pe.log`). pe3 is a
  constrained extension `where Self == T` WITH the conformance and an entry label: under the narrow rule it is
  refused (a false refusal: it is right today), and so is the locked n5 fixture
  `Tests/Fixtures/T0163/meaning/protocol-extension` if its protocol extension carries the entry label and the
  type conforms — check that fixture: if so, `T0163_2…anInitializerInAProtocolExtensionDoesNotTakeTheFrameworksCall`
  needs `.refused("to-hybrid")` in the lock patch (step 3), and the held unit test
  `T0172_1…anInitializerInAProtocolExtensionStays` (no conformance there) stays as it is.
- `T0172_4_ProtocolExtension` and the fixture `meaning/protocol-extension-specific` are ready to be turned into
  `expectDeclarationRefused(…, line:, column:)` (helper in `T0172_2_Meaning.swift.txt`).
- A1's call forms (step 4): convert-only is enough; `T0172.expectUntouched`-style unit tests on the T0140
  fixture (`״קעסטל.אנהייב(פאר: 1, קאנפיגוראציעס: 2)` → `.init(for: 1, configurations: 2)`,
  `״קיט.״קעסטל(פאר: 1, …)`), red at `f185`'s rule file, green at head and prototype (so they pass at head).
- r4 for its own task: program `evidence/W08/0172-probes/r4/a/Sources/Probe/main.swift`; command
  `probe.sh.txt <root with .build> <gikh> <r4 dir>` (A→B with `to-yiddish --module Probe`, B→C, `swiftc` of
  `c/*.swift` against the built library, run). English prints `1 own 2 factory 3 4 done`; Mode C (head and
  prototype) prints `1 own` and dies in `ModelContainer.init` called from the own `convenience init(_:)`:
  `NSUnknownKeyException … The key '״זאַך' is not defined for this NSKnownKeysDictionary` (`״זאַך` is the Mode B
  name of the `@Model` class `Item`). Not reduced: whether the second model class, the metatype parameter or the
  own initializer matters is unknown.
- After changing held tests or fixtures: recompute `evidence/W08/0172-tests-before-lock.sha256` and
  `scripts/test-counts/T0172`.

VERDICT: NOT DONE — everything D-0133 asks is written and proven (43 held tests, lock patches, red 35/57, prototype green but one); the protocol-extension hole (§3a, probe pe2) is silent under D-0133's rule, pinned by a test that is red on the prototype, and is decided (§10, the narrow rule) but not implemented in the prototype or the tests: context limit; a successor takes §10

## 11. Successor (second successor): the narrow rule of §10, steps 1 to 5

Workspace commit `7b8b6c5b`. Nothing under `Sources/` changed; no locked file changed. Sections 1 to 10 stand
except where this section says otherwise (§3a "not prototyped", §4's `T0172_4` row, §5's last bullet, §6's
numbers and §8 are superseded here).

### 11.1 Step 1: the prototype and the probes

The prototype (`evidence/W08/0172-prototype.diff`, now with proper `---`/`+++` headers: `patch -p1` applies it
to `7b8b6c5b`) is extended by about 130 lines:
- `ModeCFallbackContexts.swift`: `ConformanceCollector` (the inheritance clauses of every `protocol` and of
  every `extension`, `A & B` and `@attribute A` looked into), `closedConformances` (protocol name → library
  types), `libraryNamespace` (alias, `N` not declared by the target, `M.N`; only types with a variadic
  initializer entry), and the protocol branch of `ownVariadicInitializers`.
- `ModeCTargetFacts.swift`: `LibraryConformance(protocolName:namespace:)`, `libraryConformances`, the line
  `library-conformance⟶protocol⟶namespace` after `library-alias`; the scan fills the closed relation.
- The error case is `ownInitializerOnLibraryType(position:conformingType: String? = nil)`.

English against Mode C (`evidence/W08/0172-probes/pe1` to `pe12`; logs `results-pe-narrow-proto.log`,
`results-pe-narrow-head.log`). "refused" = `to-hybrid` exits 1 with
`<file>:<line>:6: error: this initializer shares an argument label with a variadic initializer of the library
type ״מאָדעל־קאָנפֿיגוראַציע, which the program makes conform to the protocol it extends; Gikh cannot keep the
meaning of calls to it: give it another label or make it a static factory (docs/b-to-c.md §4.7)`.

| Probe | Program | English | head `7b8b6c5b` | prototype | prototype `--no-target-facts` |
|---|---|---|---|---|---|
| pe2 | `extension P { init(for: Item.Type) }`, `extension T: P {}`, same file | `1 own 2 own 3 own 4 own done` | compile error (rejected label) | refused `main.gikh:7:6` | refused |
| pe4 | the same, protocol extension in `Proto`, conformance in `Conf` | `1 own 2 own 3 own done` | compile error | refused `Proto.gikh:4:6` | **silent** `1 2 3 own done` (limit) |
| pe5 | `protocol Q: P`, `extension T: Q` | `1 own 2 own 3 own done` | compile error | refused | refused |
| pe10 | pe5 across files | same | compile error | refused `Proto.gikh:4:6` | **silent** (limit) |
| pe9 | `typealias A = T`, `extension A: P` | same | compile error | refused | refused |
| pe11 | alias, conformance, protocol extension in three files | same | compile error | refused | **silent** (limit) |
| pe6 | `init(named:)` (no entry label), T conforms | `1 own 2 3 own done` | right | right, left alone | (same) |
| pe7 | `init(for:)`, only an own struct conforms | `1 own 2 own 3 done` | compile error (F3) | right, left alone | (same) |
| pe3 | `where Self == T`, `init(for:note: = "")` | `1 done` | right | refused (**false refusal**, accepted) | refused |
| pe8 | `where Self: Tagged`, T conforms to both | `1 own 2 own 3 own done` | compile error | refused (rightly) | refused |
| pe12 | `where Self == Box` (own struct), T conforms to the protocol too | `1 own 2 done` | right | refused (**false refusal**: the `where` clause is not read) | refused |
| pe1 | `init(isStoredInMemoryOnly: Int)`, T conforms | `1 own 2 own 3 own 4 done` | compile error | refused | refused |

The silent result of D-0133's rule alone is what `--no-target-facts` shows for pe4 (and §3a for pe2).

### 11.2 Step 2: the tests (held, `Tests/Fixtures/T0172/held/`; 69 in all, `scripts/test-counts/T0172`)

| Suite | Tests | Head + skeleton | Pins |
|---|---|---|---|
| `T0172_1`, `T0172_2`, `T0172_3` | 18 + 17 + 7 | as §4 | unchanged in content; `T0172.expectRefused` takes `conforming:`, `expectDeclarationRefused` takes `naming:` |
| `T0172_4_ProtocolExtension` (rewritten) | 8 | 7 red, 1 passes | whole programs: pe2 refused at `main:7:6` and the message names the type; the same with `--no-target-facts`; pe4 refused at `Proto:4:6`, the two other files written; pe5; pe9; the T0163 n5 fixture refused at `main:10:6`; pe6 and pe7 convert, build and print the English output |
| `T0172_5_ProtocolExtensionRefused` (new) | 13 | 9 red, 4 pass | unit, T0140 fixture: same-file conformance in any order, any label; `M.T`, umbrella, several protocols listed, a conformance extension with members; inheriting protocol (one and two steps, the extension of the inheriting protocol, NOT the reverse direction); alias (same file, nested, another file's); the fact (refused with, converted without); the scan's closed relation, sorted, absent when no such type conforms; the facts line after `library-alias`, read back, out of order refused; the first refused initializer of either kind with its payload; not refused: no entry label, own conforming types, a type without variadic entry and its alias, another protocol, a name the target declares, a requirement in the protocol body, a static factory, no variadic table; the constrained extension refused (the test that flips if the rule is narrowed) |
| `T0172_6_CallFormsKept` (new, step 4) | 6 | 1 red (alias), 5 pass | `T.init(…)`, `M.T(…)`, umbrella, `M.T.init(…)`, the reference `T.init(l1:l2:)`, `self.init`/`Self(…)`/`Self.init(…)` in an extension, the alias forms; English labels, fallback rows, round trip; what does not name the type stays Yiddish. With the rule file of `f185fcf9`: 5 red, the control passes |

New fixtures: `meaning/protocol-extension-{other-file,inherited,alias,own-label,own-type}` (25 cases now).

**What a wrong implementation could still pass:** recording only protocols the target declares, or also library
protocols, in the fact (not pinned either way; the prototype records every name in the conformance clause);
`A & B` in a conformance clause; a protocol alias (`typealias PA = P`: not followed by the prototype, a limit);
a nested protocol named `Outer.P`; inheritance between LIBRARY protocols (not followed: a limit); which type is
named when several conform (prototype: the first by namespace that shares a label); the message's wording beyond
the two phrases and the type's name; the meaning tests use `ModelConfiguration` only.

### 11.3 Step 3: the locked n5 fixture

`Tests/Fixtures/T0163/meaning/protocol-extension/english/main.swift` reads `protocol Memoryish {}`,
`extension ModelConfiguration: Memoryish {}`, `extension Memoryish { init(isStoredInMemoryOnly: Bool) { … } }`.
A library type with a variadic entry conforms, and `isStoredInMemoryOnly` is an entry label: the narrow rule
refuses it (prototype: `main.gikh:10:6`). It prints `1 done` in English and in Mode C today: a false refusal,
of the accepted kind. The lock patch `T0163_2_OwnInitializerMeaning.swift.patch` now also changes
`anInitializerInAProtocolExtensionDoesNotTakeTheFrameworksCall` to expect `.refused("to-hybrid")` (with a
comment and the header). `T0172_4.theFixtureOfTask0163IsRefused` pins the position.

### 11.4 Lock changes as they now stand (`evidence/W08/0172-proposed-lock-change/`, all three `git apply --check` clean)

- `W04Support.swift.patch`: two lines in `fp(_: BToCError)`: the case with its two payloads; the fingerprint of
  a nil `conformingType` is the one of the earlier patch.
- `T0163_1_OwnInitializerRuleB.swift.patch`: unchanged (byte-identical when regenerated).
- `T0163_2_OwnInitializerMeaning.swift.patch`: `other-label`, `defaulted-parameter` and now
  `protocol-extension` expect `.refused("to-hybrid")`; only `control` still prints.

### 11.5 Step 4: r4, for its own task

- Program: `evidence/W08/0172-probes/r4/a/Sources/Probe/main.swift` (two `@Model` classes; an own unlabelled
  `convenience init(_:)` on `ModelContainer` calling `self.init(for: kind, Other.self, configurations: …)`; a
  static factory).
- Command: `bash evidence/W08/0172-probes/probe.sh.txt <root with .build> <gikh> <the r4 directory>`
  (`to-yiddish --module Probe`, `to-hybrid`, `swiftc` of `c/*.swift` against the built library, run).
- English prints `1 own 2 factory 3 4 done`. Mode C (head and prototype) prints `1 own` and dies in
  `ModelContainer.init`: `NSUnknownKeyException … The key '״זאַך' is not defined for this
  NSKnownKeysDictionary` (`״זאַך` is the Mode B name of the model class `Item`). Not reduced, not rerun by me.

### 11.6 Step 5: runs (scratch copy of `7b8b6c5b` + the files of this lane)

- Red, head + skeleton (`0172-skeleton.diff`, regenerated for the new API) + the three lock patches:
  `swift test --skip-build --filter 'T0172_|T0163_'`: 83 tests, 53 fail, 30 pass, 8 s, no crash, no hang.
  `evidence/W08/0172-red2-run.log`.
- Green, prototype + lock patches (+ the rejected label removed from `docs/b-to-c.md` in scratch): the same
  filter: 83 tests pass. `evidence/W08/0172-green-new3-run.log`.
- Whole suite on the prototype: 1184 tests (1115 + 69), 32 fail with 111 issues, all in `T0156_1`, `T0156_2`,
  `T0157_1`, `_3`, `_4`, `T0158_1`, `_3` (suites `T0157_2`, `T0158_2` fail with them): the same 32 tests and
  111 issues as the predecessors' run; nothing else red. `evidence/W08/0172-green-full2-run.log`.
- Apps (`evidence/W08/0172-apps2.txt`): charts 8 files, cli 7, swiftdata 10, swiftui 8, viewer 9; `diff -r`
  of Mode C, maps, fallback reports and logs, prototype against the head's tool: empty; 0 refusals; the
  target facts of the five apps are byte-identical (no `library-alias`, no `library-conformance` line).
- Mutation run of the new rule (`evidence/W08/0172-mutation-run.txt`): 12 mutations, each fails at least one
  test (inheritance not followed; alias not resolved; label check dropped; non-variadic type counted; scan
  not filling; payload dropped; fact ignored; declared name ignored; first inherited name only; same-file
  conformances dropped; line order; module-qualified conformance).
- `python3 -I scripts/testlock.py verify`: only "not locked"/"uncommitted new file" lines.
- No command refused by the permission system; no unexplained failure; nothing under `evidence/spurious/`.

### 11.7 Choices no decision settles (for the orchestrator to record)

1. The error case keeps its name and gains `conformingType: String? = nil` (so every existing
   `.ownInitializerOnLibraryType(position:)` still compiles); its value is the Mode B name of the type as the
   manifest spells it, not the alias and not the English namespace.
2. The fact is `library-conformance⟶<protocol name as written>⟶<namespace>`, the closed relation, last in the file.
3. The `where` clause of the protocol extension is not read (pe3, pe8, pe12 refused; pe12 is a false refusal
   the decision did not name: the constraint names an own type).
4. An initializer in the extension of an inheriting protocol the type conforms to is refused too; the
   reverse direction is not.
5. Limits to document in §4.7: `--no-target-facts` across files (pe4, pe10, pe11 silent); another module;
   a protocol alias; inheritance between library protocols; a library protocol the type already conforms to.

### 11.8 Not done

- The docs (`docs/b-to-c.md` §4.7, the facts file format) are not drafted: the implementer's.
- r4 is written up, not reduced. pe probes were not run with `f185`'s tool (only `T0172_6` was).
- The amendment's text is not in `DECISIONS.md` (the orchestrator's).

### 11.9 Files added or changed by this successor (nothing locked changed)

- Changed (not locked): `held/T0172_1_OwnInitializerRefused.swift.txt` (header, `conforming:`),
  `held/T0172_2_Meaning.swift.txt` (`naming:`), `held/T0172_4_ProtocolExtension.swift.txt` (rewritten),
  `Tests/Fixtures/T0172/README.md`, `scripts/test-counts/T0172` (69), `evidence/W08/0172-prototype.diff`,
  `0172-skeleton.diff`, `0172-tests-before-lock.sha256`, the two lock patches named in 11.4, this report.
- Added: `held/T0172_5_ProtocolExtensionRefused.swift.txt`, `held/T0172_6_CallFormsKept.swift.txt`, the five
  `meaning/protocol-extension-*` fixtures, `evidence/W08/0172-probes/pe4` to `pe12`,
  `results-pe-narrow-{proto,head}.log`, `evidence/W08/0172-{red2,green-new3,green-full2}-run.log`,
  `0172-apps2.txt`, `0172-mutation-run.txt`.
- Scratch `tests-0172/`: `copy/` holds the prototype sources with all held tests activated; `d-proto/b/Sources`
  the prototype, `d-skel/b/Sources` head + skeleton; build output and tool binaries deleted.

VERDICT: DONE
