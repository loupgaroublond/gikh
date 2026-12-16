+++
id = "0147"
title = "W09d.11 on swiftdata: 58 source lines resolve to other declarations in Mode C than in Mode A"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T04:10:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0147-0153-diagnosis-report.md", "evidence/W09/0184-proposed-lock-change/trial.log", "evidence/W09/0184-review.md"]
closed_reason = "D-0124 and D-0168: the 58 lines are classed, the artefacts removed by reviewed lock changes, W09d.11 passes on a reviewed one-line list"
+++

## Acceptance criteria

Check W09d.11 on the converted `Examples/swiftdata` (D-0117) reports 58 lines (1282 references on 271 lines compared). Classes seen in `.build/check-logs/W09d.11.log`: a back deployment thunk in Mode C where Mode A has the function itself (`Date.now`); `(extension):SwiftUI.EnvironmentValues.dismiss` in Mode C for the original's getter; `SwiftUI.Color.red` in Mode C where Mode A reaches `ShapeStyle where Self == Color` `.red`; closures that differ only in a nested type name; default-argument references (`Alignment.center`, `TaskPriority.userInitiated`) present only in Mode C; `_allocateUninitializedArray` only in Mode C.

- Every one of the 58 lines is put in a class with its cause, in a report.
- A class that is a real difference of meaning or of the declaration reached (the `.red` case looks like one) is fixed in the transpiler or the generator, tests first.
- A class that is an artefact of the comparison (wrapper inlining, thunks, default arguments) is shown to be one; if the locked helper `scripts/examples/check-11.sh` has to change, that is proposed as a lock change with its reasoning, not done.
- W09d.11 passes for swiftdata.

## Notes

2026-12-02: diagnosed (`evidence/W09/0147-0153-diagnosis-report.md`): 123 lines on swiftdata, cli and viewer; 104 artefacts of the comparison, 18 real differences of the declaration reached (same behaviour in these apps), 1 harmless. Lock changes P1 to P4 are proposed (`evidence/W09/0147-proposed-lock-change/`) and under independent review; the fixes are tasks 0156 to 0160. swiftui and charts wait for task 0151.

2026-12-02T07:26:00Z: lock changes P1 to P4 applied as review 27 corrected them (D-0124; `evidence/W00/review-27-p1p4.md`). Lines left by the review's runs: swiftdata 11, cli 17, viewer 11.

2026-12-02T07:45:00Z: the orchestrator's own run with the helpers of D-0124 (`evidence/W09/parity-checks-after-d0124.log`): W09a.11 17 lines, W09d.11 11, W09e.11 11; W09a.12, W09d.12, W09e.12 pass.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: every line classed with its cause (`evidence/W09/0147-0153-diagnosis-report.md`: 104 artefacts, 18 real differences of the declaration reached, same behaviour); real differences fixed (tasks 0156 to 0160) and artefact helpers changed only by reviewed lock changes (D-0124, `evidence/W00/review-27-p1p4.md`); W09d.11 passes: `evidence/W09/0184-proposed-lock-change/trial.log:90` (1 listed, 0 unlisted, 0 stale), review `evidence/W09/0184-review.md:382` APPROVE WITH CHANGES, D-0168 (in effect), task 0184 done. The one listed line (OPTIONAL .some) is classified in `scripts/examples/known-differences/swiftdata.txt`; emptying the list is task 0185 (open).
