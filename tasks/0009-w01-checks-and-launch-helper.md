+++
id = "0009"
title = "W01 checks W01.1–W01.8 and scripts/launch-app.sh"
status = "done"
waypoint = "W01"
kind = "test"
priority = 0
owner = "checks-w01 (sonnet)"
depends_on = []
created = 2026-11-28T03:30:00Z
updated = 2026-11-28T08:20:00Z
evidence = ["evidence/W02/check-full-pass.log", "evidence/W01/checks-report.md", "evidence/W01/xcode-hello.png"]
closed_reason = "All W01 checks pass; the screenshot path of launch-app.sh ran for real"
+++

Write `scripts/checks/W01.1.sh` … `W01.8.sh` and `scripts/launch-app.sh` against the contract in
`Spikes/README.md`, without seeing the fixtures' implementation. Written by a different agent from
the one building the fixtures. Model: sonnet (mechanical, contract-driven).

## Acceptance criteria

- Each check fails with a clear reason when its fixture is missing or violates the contract, and
  passes only when the handover's criterion is really met.
- No check leaves the working tree changed (the runner enforces this).

## Status

All eight checks written and each shown to fail on a violating fixture
(`evidence/W01/checks-report.md`). The screenshot success path of `launch-app.sh` has not run yet
(locked screen), so this stays in review until W01.6 and W01.8 have passed once.
