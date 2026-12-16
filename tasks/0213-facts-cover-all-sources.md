+++
id = "0213"
title = "The target facts cover the imports of all Swift sources of a target, not only the .gikh files"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/W09/0213-review.md"]
closed_reason = "merged and locked, D-0165"
+++

## Acceptance criteria

- An import of a module the library does not know in a plain `.swift` file of the target makes the label-restoring rule stand back (plugin path and `to-hybrid`).
- The facts-file path (`target-facts`, `transpile-for-build --target-facts`) is pinned by tests; the review's mutants M8, M10, M11, M16 are killed.
- Held tests first (suites `T0213_*`).

## Notes

D-0163.
