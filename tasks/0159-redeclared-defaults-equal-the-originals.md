+++
id = "0159"
title = "A generator test that every redeclared default argument of a wrapper is the interface's text"
status = "open"
waypoint = "W09"
kind = "test"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T07:05:00Z
updated = 2026-12-02T07:05:00Z
evidence = ["evidence/W09/0147-0153-diagnosis-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Diagnosis report §8 item T4. Lock change P3 (W09x.11 tolerates the references a wrapper's redeclared default arguments add) leans on the wrappers' defaults being the originals'. Pin it: for every wrapper, each default argument and each magic-literal default (`#fileID`, `#line`) is the interface's text. Removes no line; a wrong default would otherwise be invisible to W09x.11 after P3.
