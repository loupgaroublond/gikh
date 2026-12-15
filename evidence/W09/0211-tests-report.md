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
