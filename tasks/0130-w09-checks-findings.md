+++
id = "0130"
title = "Findings of the W09 check scripts: scan counts an app's own extension method; @main; stale checklists"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-11-30T22:15:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/0130-implementation-report.md", "evidence/W09/2026-12-15-full-check-run.txt", "evidence/W09/0204-impl-report.md"]
closed_reason = "D-0103, D-0104, D-0107: F2 fixed, F3 and F5 met; the regressions of F2 are tasks 0141, 0143, 0164"
+++

## Acceptance criteria

From `evidence/W09/checks-report.md` §5 (the checks author; in the lane's workspace until merged).

- F2: `gikh scan` does not report an app's own extension member of a framework type as a missing
  framework symbol (`extension Array { func average(of:) }` in the charts app shows as
  `Swift.Array average(of:)`). Until then check W09.0 cannot pass. Tests first. (Tooling lane, after
  task 0121.)
- F2, the two real gaps: `CGPoint.y` and `DismissAction.callAsFunction()` are selected and wrapped
  (library lane, with task 0125).
- F3: `@main` reaches Mode C as the word `main`, which is not in the keyword table; the fallback
  report lists it (class `attribute`) so that W09x.10 does not count it as hidden English (W09 B→C
  lane).
- F5: each app's CHECKLIST.md cites lines that hold the names it claims, after D-0089's edits and
  the move to `.gikh` paths (cli 8, swiftui 121, charts 6, swiftdata 4, viewer 6 stale entries).
  Done by each app's conversion lane.
- F1 (xcodegen writes a local package path verbatim) and F4 (no ArgumentParser program compiles in
  Mode C before plan item P4) are recorded here for the lanes that meet them; no separate work.

## 2026-12-01: F2 restated (D-0103)

The tests author found that F2 is not a defect of the scan on a complete index store: check W09.0's script builds a store that holds one file per app. What F2 now asks for, with tests locked (`T0130_*`, 29 tests, 13 fail until the fix; `evidence/W08/0130-tests-report.md`):

- `gikh scan` and `gikh audit` refuse an index store that is incomplete by D-0103's rule (exit 2, a `gikh: ` message with the word `incomplete` and a missing file).
- The syntactic path treats an own static member or initializer on a framework type as the program's own.
- `scripts/examples/w09-0.sh` lines 66 to 67 are replaced by a reviewed lock change (the lines are in the tests report §2) so its store has a unit per source file.
- The implementer runs the real W08.1 and W08.3 with the refusal in place.
- With complete stores the five apps show six real missing symbols (`UserDefaults`, `UserDefaults.set(_:forKey:)`, `UserDefaults.standard`: task 0125; `NSRange.init(_:in:)`, `App.init()`, `DismissAction.callAsFunction()`: the next generator round).

## 2026-12-01

F2 is done: the scan and the audit refuse an incomplete index store and the syntactic path knows own static members and initializers (merged at `9bc1e0a`; 941 tests pass in the orchestrator's run; D-0103, D-0107); check W09.0's script indexes every source file (lock change D-0104). The two real gaps F2 named are selected (task 0125). F3 (`@main` in the fallback report) and F5 (stale checklist entries; the skeleton lane fixed 37 against a trial conversion, to be regenerated at the final conversion) remain.

## 2026-12-01: after the independent review

The independent review found one regression of F2's syntactic part (task 0141) and three kinds of complete store that are refused (task 0143). F3 and F5 remain open here.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). F2: scan and audit refuse an incomplete store and the syntactic path knows own statics (`evidence/W08/0130-implementation-report.md`; D-0103, D-0104, D-0107; the T0130 tests); `CGPoint.y` and `DismissAction.callAsFunction()` are selected (`bibliotek/selection.yaml:182`, `:652`); `evidence/W09/2026-12-15-full-check-run.txt:94` `PASS W09.0` (type check 0 errors, no missing words, no + line). F3: `@main` is reported, not hidden: dictionary 5 entry `main` (`bibliotek/macros-and-selectors.yaml:4`, task 0098); `evidence/W11/baseline/cli/check-10.log:3` lists `macro 1/1` for the cli, and `evidence/W09/0204-impl-report.md:164-170` W09a.10 to W09e.10 PASS (the class is `macro`, not the `attribute` the note proposed: the effect, a reported row, is the same). F5: `evidence/W09/2026-12-15-full-check-run.txt:98,110,122,134,146` PASS W09a.1 to W09e.1 (every cited CHECKLIST line holds its name). F1 and F4 were notes. The independent review's findings are tasks 0141 (this close-out), 0143 (open) and 0164.
