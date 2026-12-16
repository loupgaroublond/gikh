# Task 0211: tests lane report (INTERIM, written early)

Workspace `.worktrees/rev-0204`, on `mswssuok`. Held tests for what the review of the 0204 fix found
(`evidence/W09/0204-review.md`) and for the orchestrator's tentative rulings (to be D-0161).

Plan: `Tests/Fixtures/T0211/held/` with `T0211Support`, `T0211_1_Rulings` (red today: rulings 1 to 3 are not
implemented) and `T0211_2_StandBackConditions` (green today: the class and position of the rows, the `init`
forms, one test per surviving mutant that has an effect); the held `T0204_1.withoutTargetFactsToo` corrected in a
commit of its own.

Found before any test was written (run, English only, Swift 6.4.4): **an `import ZzLib` in ONE file of a target
makes ZzLib's `extension Array { public func drop(while:) }` win in EVERY file of the target.** A file without
the import still calls the module's member. So ruling 1 as worded ("in a file that imports a module the library
does not know") leaves the silent case open for the other files of that target; the rule has to stand back for
the whole target. A held test pins the safety property for that program.

Nothing else is done yet.

## State after the cut-off (interim)

Done and committed: held `Tests/Fixtures/T0211/held/` (support, `T0211_1_Rulings` red, `T0211_2_StandBackConditions`
green) with its README; the held `T0204_1` correction in a commit of its own; a first run of both suites.
Mutants run against `T0211_2`, each killed, sources restored after each batch: R2, R3, R5, R7, R8, R10, R13, R14,
R16, R20. R19 was run and **survives** (to be looked at). Left: R19, R21, R25, two mutants of my own on `Self.init`
and `T<…>.init`; the red-run log; the whole suite with the files inactive; the lock verifier; the mutation table;
this report in full. R18 has no effect on today's dictionaries (measured: 253 labels, none with two readings).

---

# Final report (replaces the interim notes above where they differ)

## What the suites pin (held under `Tests/Fixtures/T0211/held/`)

`T0211Support`: report rows with column, the two-module project (`ZzLib` plus a program, built with swiftc), "same output
or compiler refusal".

`T0211_1_Rulings` (RED today, 6 tests fail, 3 `control_` tests pass; `evidence/W09/0211-red-run.log`):
- ruling 1 (D-0161 item 1, widened): with a module the library does not know imported anywhere in the target, English
  output == Mode C output or the compiler refuses; the rule restores nothing (no row, no English label). Programs: the
  review's, a compound name `drop(while:)`, and `two-modules-import-in-another-file` (import in a file other than the
  call's). That last one was added to `whereAnUnknownModuleIsImportedTheRuleDoesNotApply` in this run; the comments
  that said "in a file" now say "in a target" (nothing else said "in a file").
- ruling 2: under `--no-target-facts` the rule does not apply and an own member of another file is never replaced.
- ruling 3: an own member with a labelled variadic keeps its label (one file, another file).
- controls: the two-module project compiles; known modules still get their labels; with the facts the own member of
  another file is meant.

`T0211_2_StandBackConditions` (GREEN today, 8 tests): every stand-back condition of §4.18 (type after a dot, payload
case, compound names, `own-case` of another file, `own-case` explained by a function, parameters left out,
unlabelled variadic before a label), the report row (class `untranslated`, one per label, at the label, order),
trailing closures (counted; further labels restored), a label without a certain reading, the `init` forms
(`self.init`, `Self.init`, `Self.init(id:name:)`, `Box<String>.init`, `Box<Int>.init(id:value:)`), a premise control.

## Verified

- Red run: `T0211_1`: 6 fail as declared, 3 controls pass; `T0211_2`: 8 pass as declared. No test needed fixing for that.
  README counts corrected (17 tests, not 15).
- Mutants: table in `evidence/W09/0211-mutation-run.md`; all 15 listed killed, R19 included (it was stale), R21, R25 and my
  S1, S2 on `Self` and `T<…>.init` killed. No timeout occurred.
- Whole `swift test` with the T0211 files inactive: 1181 tests, 21 distinct failing tests, all in `T0157_*`/`T0158_*`.
- `python3 -I scripts/testlock.py verify`: "not locked" lines for the T0204/T0205/T0211 files; plus "uncommitted change
  to a locked path" for two T0211 files (README, T0211_1) which were uncommitted at the time of the run, and a final
  line "lock: 15 problem(s)". Rerun after the commit to confirm only "not locked" lines remain.

## Not verified / gaps

- `T0211_1` red tests are red for the stated reasons only as far as the first failing expectation shows; whether an
  implementation of the rulings makes them green is untested (no implementation exists). `underTheOptOut…` assume the
  flag name `--no-target-facts`, as the held `T0204_1` does.
- Ruling 1's widening is pinned by one program (import in another file, call in `main`). Not pinned: an import in a
  file of the target of a module the library does know next to one it does not; a target whose only unknown import
  is behind `#if`; `@testable import`, `import struct ZzLib.X`. A wrong implementation restoring labels everywhere
  except in the importing file would fail only the `importElsewhere` program; one that treats "unknown module" by a
  fixed list could pass.
- The class-of-row pin (R10) is on one program; R18 has no effect today (no label with two readings).
- Safety tests accept a compiler refusal, so an implementation that always refuses passes the safety test; the
  "restores nothing" tests and controls bound that.
- Yiddish is compared by scalars; the wrapper library is found as the one non-ASCII static library beside `gikh`.
