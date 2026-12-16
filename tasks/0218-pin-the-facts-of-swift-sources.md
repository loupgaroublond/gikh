+++
id = "0218"
title = "Tests that pin the facts of plain .swift sources on the plugin path"
status = "open"
waypoint = "W11"
kind = "test"
priority = 2
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

Findings F2, F4, F5 of `evidence/W09/0213-review.md`:

- A scripted check through the real plugin (`swift build` of a two-target package) kills the mutants M10 and M11 (the plugin does not hand the `.swift` files to the facts step, or does not declare them as inputs).
- Tests kill M4 (imports with attributes ignored), M8 (choice 2 of task 0213 undone) and M1, M2, M7.
- In Xcode a `.swift` file excluded from the target does not count.

## Notes

D-0165 item 5.
