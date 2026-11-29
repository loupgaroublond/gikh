+++
id = "0065"
title = "W07 checks W07.1–W07.7 in scripts/checks"
status = "review"
waypoint = "W07"
kind = "test"
priority = 1
owner = "checks-w07 (sonnet)"
depends_on = ["0063"]
created = 2026-11-28T22:29:02Z
updated = 2026-11-29T06:28:52Z
evidence = []
closed_reason = ""
+++

One script per criterion, as the test plan specifies (§3.2 to §9.2), and the client fixture of §4.2.

## Acceptance criteria

- Scripts exist, are locked, and `scripts/check.sh` runs them.

Written (`evidence/W07/checks-report.md`): seven scripts and the client fixture `Spikes/bibliotek-client/`.
Against a mock each reaches its pass line (including a real build of the client) and each fails on its
forbidden case. Not yet run against the real SDK, a real `gikh bridge` or the real selection. The block W08
replaces in W07.5 is marked. Hashes in `evidence/W07/check-scripts-before-implementation.sha256`. Held in
`.worktrees/w07-checks`; locked after their first real run and before the W07 implementation is merged.

Amended for D-0044 (`evidence/W07/checks-amendment-report.md`): W07.1 requires the `ObjectiveC` and `Symbols`
inputs; W07.2 has the implicit-import step with a new fixture `Spikes/bibliotek-implicit/` whose `.gikh`
was written from explicit code points and passed through the real `gikh fmt`. All seven pass on the
updated mock and fail on each forbidden case; the new step has run only against a mock plugin. Hash list
replaced.
