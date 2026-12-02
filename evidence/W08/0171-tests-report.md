# Tasks 0171 and 0167: tests before the fixes (tests author's report)

Workspace `.worktrees/t0171-tests`, at commit `7b8b6c5b`. Nothing under `Sources/` is changed here.

## Summary

56 tests in six suites (four held files), 11 fixture programs, a scratch prototype, a one-line lock change proposed.
At head (`7b8b6c5b`, with an API-only skeleton so that everything compiles): 31 pass (the pins), 25 fail (red by
design). With the prototype and the lock change, in the whole suite: 1171 tests, 32 fail, all in `T0156_*` (11) and
`T0157_*`/`T0158_*` (21), the other lanes' red; the 56 new ones pass. The five apps: Mode C, maps and fallback
reports byte-identical between the head tool and the prototype; no app refused.

## Task 0167: the facts at head (`7b8b6c5b`)

| # | Case | English prints | Mode C at head |
|---|---|---|---|
| a1 | `typealias Setup = T; extension Setup { init(l:) }`, one file: `T(l:)`, `Setup(l:)`, `T.init(l:)`, `Self(l:)` in the extension | `1 own 2 own 3 own 4 own done` | `1 2 own 3 4 own done` (**silent** at `T(l:)` and `T.init(l:)`) |
| a2 | alias, extension, calls in three files | `1 own 2 own done` | `1 2 own done` (**silent**) |
| a3 | alias, implicit `.init(l:)` | `1 own 2 own done` | refused (the 0163 label; the alias extension's initializer is an own member with those labels) |
| a4 | alias of an alias, the first written `M.T` | `1 own 2 own done` | `1 2 own done` (**silent**) |
| a5 | alias nested in an own type, `extension Box.Setup` | `1 own 2 own done` | `1 2 own done` (**silent**) |
| c1 | implicit `.init(l:)`, own initializer in another file | `1 own done` | refused with the facts; with `--no-target-facts` `1 done` (**silent**) |
| m1 | another module declares `public init(isStoredInMemoryOnly: Bool)` on T | does not compile: `ambiguous use of 'init'` at all three call forms | does not compile either |
| m2 | another module declares `init(isStoredInMemoryOnly: Int)`; `T(l:)`, `T.init(l:)`, `.init(l:)` | `1 own 2 own 3 own done` | compile error at the implicit `.init` only (types differ): loud |
| m5 | another module declares `init(_ name: String, isStoredInMemoryOnly: Bool)`; the three forms | `1 own 2 own 3 own done` | `1 own 2 own 3 done`: the two forms that name the type are RIGHT, the implicit `.init` is **silent**. The same whether the other module is a Gikh module (its Mode C declares the English label) or an English Swift module |
| m3 | another module declares `init(schema: Schema)` (a label of NO variadic entry) | `1 own 2 own 3 own done` | other module as Gikh: right in all three. Other module as an ENGLISH Swift module: `1 2 3 done`, **silent in all three forms** (not rule B: the Yiddish label reaches the wrapper; a general limit of importing an English module that overloads a library member, wider than this task) |

Notes: across modules the English itself is ambiguous when the other module's initializer ties with the
framework's (m1); it is only chosen when it is strictly better (m2, m5), unlike the same module. A file that
imports a module outside the library cannot call `print` unqualified in Mode C (m1: `cannot find 'דרוקן'`,
loud; the §4.7 import guard).


## Choices for the orchestrator (numbered; the tests pin the recommended ones)

1. **Task 0167 (1), the alias: COVER it, with a new target fact.** A file-scope `typealias A = T` / `= M.T` /
   `= <another such alias>` (no generics) counts as the library type: in `extension A { init… }`, `A(l:)`,
   `A.init(l:)`, the reference, `Self`/`self.init` in the extension. Same file: from the file's own syntax.
   Another file: a new list `TargetFacts.libraryAliases` (name, manifest namespace), facts-file line
   `library-alias⟶name⟶namespace` written last; facts without aliases write the bytes they wrote before (the
   precedent of D-0100 item 1; the five apps' facts are unchanged). Yes, (1) needs a fact: without it the file
   with the extension only knows `A` as "a name the target declares" and cannot tell an alias from an own type.
   Rejected: refusing by label over every `extension <declared name> { init(l:) }` (false refusals for own types
   declared in another file, and `for` is a common label).
   1a. **Left silent, to decide:** an alias nested in an own type (`extension Box.Setup`, probe a5), a generic
       alias, a local alias. The prototype does not cover them; no test demands them. Cheapest honest answer: a
       documented limit in §4.7. A refusal would need the scan to record nested aliases by path.
   1b. With `--no-target-facts` the cross-file alias (probe a2) stays silent: it falls under choice 3.
2. **Task 0167 (2), another module: the forms that name the type need nothing; REFUSE the implicit `.init`.**
   Facts (m5): `T(l:)` and `T.init(l:)` are right at head, whether the other module is Gikh or English, because
   rule B writes English labels and the compiler ranks as in the English. Only the implicit `.init(l:)` is silent.
   The target's sources cannot know what another module declares, so: an implicit `.init` whose labels are all
   labels of a variadic initializer entry, in a file that imports a module that is neither a library module nor
   the umbrella, is refused with the same error (the condition `own.importsOtherModule`, which the variadic
   function rule already uses). One condition in the code; a false refusal whenever such a file uses such an
   implicit `.init` for the framework's own initializer (remedy: write the type's name).
   2a. **Honest limits to document:** (i) Swift lets an extension member of module X be found in a file that does
       not itself import X when another file of the target does (no `MemberImportVisibility`): the per-file
       condition misses that; a target-wide fact "some file imports a module outside the library" would close it
       at the price of more false refusals. Not probed. (ii) **Wider than this task, a new task is due** (m3): a
       Gikh target importing an ENGLISH Swift module that adds to a library type a member with a library
       member's name and labels of no variadic entry: Mode C keeps the Yiddish label, reaches the wrapper and so
       the framework's, in all three forms, silently. Not specific to initializers or to rule B.
3. **Task 0167 (3), no target facts: ACCEPT under the explicit opt-out, and document it.** `--no-target-facts`
   is D-0116's option for a caller that converts unrelated files; under it the other rules are already silently
   wrong across files (D-0117 item 4: `1 1 n` instead of `2 2 own`), and the default computes the facts and
   refuses. Refusing every implicit `.init` with variadic labels when the facts are empty cannot be told from a
   target that has no own initializer (`TargetFacts.empty` is both) and would refuse probe p8. No test; the
   limit in §4.7 stays, worded as "only under `--no-target-facts`".
4. **Task 0171 (b): a new case `BToCError.implicitInitializer(position:)`, with the lock change.** The patch
   (`evidence/W08/0171-proposed-lock-change/W04Support.swift.patch`) adds one line to `fp(_: BToCError)`:
   `case .implicitInitializer(let p): return "implicitInitializer(\(fp(p)))"`. Considered and not recommended:
   (a) an existing case: `.modeB(…)` and `.sourceLocationDirective` would both lie about the cause and print a
   wrong message; (b) no throw, a new field on `ModeCFile` that the commands check: needs no lock change, but a
   caller that forgets the field converts silently, which is the failure this task removes; the typed throw
   cannot be ignored.
5. **The position** is the `.` before `init` (where the name is to be typed); with several refused calls, the
   first in the text.
6. **"Nothing is written" is pinned per file**, as for every other B→C error: the refused file gets no `.swift`
   and no `.gikhmap`, `to-hybrid` exits 1 and still converts the other files of the directory
   (`theOtherFilesOfTheTargetAreStillConverted`). If the orchestrator wants nothing at all written for the
   target, that test is the one to change before locking.
7. **The message** must contain `write the type's name` (the tests check that phrase, the place
   `<file>:<line>:<column>: error: ` and exit status 1; `compile` must not show the compiler's "incorrect
   argument label").
8. `theRejectedLabelIsInNoSourceAndNoDocument` reads `Sources/` and `docs/` of the repository: the implementer
   must reword `docs/b-to-c.md` §4.7 (the prototype diff does not contain the docs).

## The tests (`Tests/Fixtures/T0171/held/`; activate by copying to `Tests/GikhCoreTests/` without `.txt`)

| Suite (file) | Tests | At head | Pins / kills |
|---|---|---|---|
| `T0171_1_OwnInitializerForms` | 16 | pass | `T.init(l:)` (M8); `M.T(l:)`, `M.T.init(l:)`, umbrella (M3); a non-library qualifier left alone; the reference (M3, M8); a reference with a foreign label left alone; `Self(…)`, `Self.init(…)`, `self.init(…)` (M2); `Self` in a nested or own type untouched; the module-qualified extension (M3); an extension of a name the target declares; C→B of every form; the implicit `.init` refused, same file and through `ownMembers` (M4, M10); control without own initializer; the label conditions (M7); a non-`init` implicit member; the accepted false refusal |
| `T0171_2_ImplicitInitializerError` | 6 | red | the error and its position: same file, facts, reference, first of several (M9), false refusal; the label gone |
| `T0171_3_FormsMeaning` (`T0171_3_Meaning`) | 6 | pass | the programs: every form prints what the English prints (M2, M3, M8); p4; p8; p2, p7 and the false refusal never build (M4, M10) |
| `T0171_4_RefusalDiagnostic` (same file) | 6 | red | `to-hybrid` exit 1, file:line:column, advice, no `.swift`/`.gikhmap`, no label; other files still converted; `transpile-for-build`; `compile`; the label in no source or doc |
| `T0167_1_AliasAndOtherModule` | 17 | 9 red, 8 pass | alias same file, `M.T`, alias of alias, other forms, facts, scan, facts file (M6); other module refusal (M5); controls |
| `T0167_2_Meaning` (same file) | 5 | 4 red, 1 pass | a1, a2, a4 print what the English prints (M6); `other-module` refused with the diagnostic (M5); the named forms converted |

Total 56 (16 + 6 + 6 + 6 + 17 + 5).
Mutations: `evidence/W08/0171-mutations.tsv` (M2 to M10 each fail at least one test; M1 did not compile as
written and was not rerun).

**What a wrong implementation could still pass:** an alias rule that also takes local or nested aliases;
a refusal with any message containing the phrase; a position pinned only on these fixtures (column 38 comes
from the bidi-marked lines `to-yiddish` writes); the meaning tests use one framework type (`ModelConfiguration`).

**The API-only skeleton** (`evidence/W08/0171-skeleton.diff`: the enum case never thrown, the facts field never
filled) exists only so that the red run compiles; without it `T0171_2` and `T0167_1` do not compile at head.

## Runs

- Red, head + skeleton + lock change: `swift test --skip-build --filter 'T0171_|T0167_'`: 56 tests, 25 fail,
  31 pass, no crash, no hang (15 s). `evidence/W08/0171-red-run.log`.
- Green, prototype (`evidence/W08/0171-prototype.diff`) + lock change + §4.7 reworded: whole suite `swift test`:
  1171 tests, 32 failed, all in `T0156_1`, `T0156_2`, `T0157_1` to `_4`, `T0158_1` to `_3`.
  `evidence/W08/0171-green-full-run.log`. (`0171-green-run-first.log` is an earlier run of the new suites, with
  one test since corrected.)
- Apps: `evidence/W08/0171-apps.txt`: charts 8 files, cli 7, swiftdata 10, swiftui 8, viewer 9; `diff -r` of
  Mode C, maps, reports and logs between head tool and prototype: empty; 0 refusals.
- Probes with the prototype: a1, a2, a4 print what the English prints; a3, c1, m2, m5 are refused by
  `to-hybrid` (`main.gikh:5:38: error: … write the type's name before it`); a5 and the `--no-target-facts` runs
  as at head.
- `python3 -I scripts/testlock.py verify`: only the new files reported as not locked (35 files).

## Observations outside the tasks

- In the FIXTURE keyword table `פאר` is also the keyword `for`; a reference's argument name `T.init(פאר:טעם:)`
  comes out `T.init(for:טעם:)` at head (the keyword spelling, not rule B). Whether the real lexicon has the same
  collision in a reference of an OWN function (`f(פֿאַר:)`) was not probed; if so it is a compile error, not silent.
- A file that imports a module outside the library cannot call `print` unqualified (m1; loud).

## Not done

- No mutation run at head alone (the mutations were applied to the prototype tree); M1 not rerun.
- The MemberImportVisibility leak (choice 2a i) and the nested alias (1a) are not probed further / not covered.
- The two-module programs are probes (`evidence/W08/0171-probes/m1`…`m5`, `mprobe.sh.txt`), not tests: the
  suite does not build a second module.
- No command was refused by the permission system; no unexplained failure; nothing under `evidence/spurious/`.

## Files added (nothing existing changed)

- `Tests/Fixtures/T0171/README.md`, `held/T0171_1_OwnInitializerForms.swift.txt`,
  `held/T0171_2_ImplicitInitializerError.swift.txt`, `held/T0171_3_Meaning.swift.txt`,
  `held/T0167_1_AliasAndOtherModule.swift.txt`, `meaning/<11 cases>/{english,gikh}` (+ `other-module/lib/Lib.swift`)
- `scripts/test-counts/T0167-T0171` (56)
- `evidence/W08/0171-tests-report.md`, `0171-prototype.diff`, `0171-skeleton.diff`,
  `0171-proposed-lock-change/W04Support.swift.patch`, `0171-mutations.tsv`, `0171-red-run.log`,
  `0171-green-full-run.log`, `0171-green-run-first.log`, `0171-apps.txt`, `0171-tests-before-lock.sha256`,
  `0171-probes/` (11 programs, 2 runners, `results-head.log`)

Cleanup: the scratch copy's `.build`, the built probes, app conversions and tool copies are deleted; a two-file
`.build` stub that appeared in the workspace was removed. Workspace 31 MB, scratch 36 MB.

## Redirect received after this report was finished (NOT acted on)

The orchestrator redirected this lane (review 28, findings F1 to F5 on "Change 3"): do not pin D-0131's call
forms; evaluate instead the rule "B→C refuses the DECLARATION of an own initializer in an extension of a library
type that shares a label with a variadic initializer entry", and write the held tests for the recommendation.
None of that is done: this agent had reached the context limit its brief sets (about 180k tokens) and stops
here. Nothing above was re-examined against the review's findings.

What a successor can reuse from this lane, and what is superseded if the refusal-of-declaration rule is chosen:

- Reusable as they are: the probes (`evidence/W08/0171-probes/`, runners included; a1 to a5 answer "which
  spellings of the extension", m1 to m5 the other-module limit), the fixture programs under
  `Tests/Fixtures/T0171/meaning/` (each would become "refused at the declaration" instead of "prints the same"),
  the helpers `T0171` and `T0171M` (`expectDiagnostic` checks exit 1, file:line:column, no `.swift`/`.gikhmap`),
  the BToCError analysis (choice 4) and the lock-change patch (rename the case), the alias machinery of the
  prototype (`fileScopeAliases`, `resolve`, the `library-alias` fact) if an alias extension must be recognised
  across files.
- Superseded: `T0171_1` (pins the forms), `T0171_2` and `T0171_4` (the implicit-`.init` error), the
  other-module refusal of `T0167_1`/`T0167_2`, choices 1 to 3 and 5 to 8, the count file (56).
- Relevant facts already measured here: an alias extension in another file than the alias cannot be recognised
  without a target fact (a2), so "the declaring file's own refusal is enough without facts" holds for
  `extension T` and `extension M.T` but NOT for an extension written on an alias declared in another file;
  across modules the forms that name the type are right because rule B writes English labels (m5), which the
  simpler rule keeps.
- Not checked: F1, F2, F3 were not reproduced; the state before `7e0039ee` (`f185fcf9`) was not compared; which
  locked `T0163` tests would have to change was not worked out.

VERDICT: NOT DONE — the first brief is complete (tests, prototype, runs above); the redirect to the refusal-of-declaration rule was received at the context limit and is not started
