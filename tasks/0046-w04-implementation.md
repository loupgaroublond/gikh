+++
id = "0046"
title = "W04 implementation: B→C, source map, diagnostics, plugin, gikh compile"
status = "done"
waypoint = "W04"
kind = "feature"
priority = 0
owner = "impl-w04 (opus)"
depends_on = ["0045"]
created = 2026-11-28T20:34:03Z
updated = 2026-11-29T01:42:03Z
evidence = ["evidence/W04/implementation-report.md", "evidence/W04/check-non-gui.log", "evidence/W00/review-9-d0036.md"]
closed_reason = "Implemented against the 37 locked tests and merged at e232bbe: 275 tests pass; every check except the three GUI ones passes on the merged tree (47 of 47, plus the four lock lines), run by the orchestrator. The lock change the first real build required was reviewed (D-0036). W04.4b (launch and screenshot) is in the GUI queue, task 0056"
+++

Implement against the locked tests without touching them.

## Acceptance criteria

- Every W04 locked test passes; warnings as errors; no generated file outside `.build/`.
