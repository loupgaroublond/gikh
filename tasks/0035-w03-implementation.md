+++
id = "0035"
title = "Implement W03: Mode B lexer, keyword table generator, swift-syntax parsing and roles"
status = "done"
waypoint = "W03"
kind = "feature"
priority = 0
owner = "impl-w03 (opus)"
depends_on = ["0034"]
created = 2026-11-28T05:45:04Z
updated = 2026-11-28T06:35:07Z
evidence = ["evidence/W03/check.log", "evidence/W03/review.md", "evidence/W03/implementation-report.md", "evidence/W03/swift-test.log"]
closed_reason = "W03.0-W03.7 pass in check.sh; reviewer found the implementation honest; timings in D-0025"
+++

Fill in the W03 skeleton so the locked tests pass, without touching `Tests/`. Adds swift-syntax
604.0.0 and regenerates the fixtures' `Package.resolved`. Generates the compiled keyword table.

## Acceptance criteria

- Checks W03.1–W03.7 pass; every earlier check still passes; `check.sh` wall time before and
  after is recorded.
