+++
id = "0143"
title = "scan refuses some complete index stores, and has no way to leave a path out"
status = "open"
waypoint = "W08"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0130"]
created = 2026-12-01T10:00:00Z
updated = 2026-12-01T10:00:00Z
evidence = ["evidence/W07/gen-round-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W07/gen-round-review.md` F3 (should-fix) and F6. D-0103's rule refuses a store when an unbuilt `.swift` file shares a top-level directory with built ones: a file outside the target, an in-project `DerivedData/`, a symlinked source directory compiled by its real path. None of the checks hits it today.

- Tests first. `gikh scan` (and `gikh audit`) gets a way to leave paths out of the completeness rule (an option, or reading the target's file list), and resolves symlinks before comparing; the refusal message says how.
- D-0103 is amended with the rule as it then stands.
