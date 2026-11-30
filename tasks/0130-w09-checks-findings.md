+++
id = "0130"
title = "Findings of the W09 check scripts: scan counts an app's own extension method; @main; stale checklists"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-11-30T22:15:00Z
updated = 2026-11-30T22:15:00Z
evidence = ["evidence/W09/checks-report.md"]
closed_reason = ""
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
