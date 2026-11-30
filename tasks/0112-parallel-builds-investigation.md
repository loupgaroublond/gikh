+++
id = "0112"
title = "Is anything shared between workspaces that makes parallel builds unsafe?"
status = "done"
waypoint = "W00"
kind = "chore"
priority = 0
owner = ""
depends_on = []
created = 2026-11-30T05:45:00Z
updated = 2026-11-30T05:45:00Z
evidence = ["evidence/W00/parallel-builds-report.md"]
closed_reason = "Report evidence/W00/parallel-builds-report.md; caps recorded as D-0091"
+++

The user's instruction (2026-11-30): do not just understand spurious failures when they happen;
make sure no underlying issue blocks truly parallel work. Earlier in this attempt, builds running
at the same time in different jj workspaces failed with warnings treated as errors that a rerun
did not reproduce. The cause was never found, and the orchestrator has kept authoritative check
runs to one at a time since.

## Acceptance criteria

- The earlier failures are recovered from the session transcript and the evidence, with their
  exact diagnostics.
- Every piece of state that two workspaces' builds, tests or checks share is listed: compiler and
  clang module caches, SwiftPM caches, DerivedData, temporary directories and fixed paths used by
  `scripts/check.sh`, `scripts/checks/*.sh` and the tests, ports, app bundle identifiers, the
  index store, anything keyed by a path that is the same in two workspaces.
- A stress experiment runs the build, the tests and the non-GUI checks in at least three
  throwaway copies at once, several rounds, and every failure is captured and explained.
- The result is one of: "parallel is safe, the earlier failures were X", or a named cause with a
  remedy (a setting, an environment variable, a script change as a prepared lock change).
- Report: `evidence/W00/parallel-builds-report.md`.
