+++
id = "0035"
title = "Implement W03: Mode B lexer, keyword table generator, swift-syntax parsing and roles"
status = "review"
waypoint = "W03"
kind = "feature"
priority = 0
owner = "impl-w03 (opus)"
depends_on = ["0034"]
created = 2026-11-28T07:10:00Z
updated = 2026-11-28T07:40:00Z
evidence = ["evidence/W03/check.log", "evidence/W03/implementation-report.md", "evidence/W03/swift-test.log"]
closed_reason = ""
+++

Fill in the W03 skeleton so the locked tests pass, without touching `Tests/`. Adds swift-syntax
604.0.0 and regenerates the fixtures' `Package.resolved`. Generates the compiled keyword table.

## Acceptance criteria

- Checks W03.1–W03.7 pass; every earlier check still passes; `check.sh` wall time before and
  after is recorded.
