+++
id = "0177"
title = "Independent review of the key-path rule (task 0156), merged before review"
status = "done"
waypoint = "W09"
kind = "chore"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T17:10:00Z
updated = 2026-12-14T00:00:00Z
evidence = ["evidence/W09/0156-impl-report.md"]
closed_reason = "reviewed: PASS WITH FINDINGS; findings are tasks 0193 to 0196"
+++

## Acceptance criteria

- A reviewer independent of the author probes the rule of `ModeCKeyPaths.swift` for silent differences (English against Mode C, runnable programs), runs mutations against the `T0156_*` suites, and gives a verdict on D-0135's eight choices. Findings become tasks. A condition of `w09-done`.
