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
