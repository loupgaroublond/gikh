+++
id = "0089"
title = "A-to-B and B-to-A can turn a name into a keyword through a spelling change"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 0
owner = "tests-w06 (sonnet), then impl-w06 (opus)"
depends_on = []
created = 2026-11-29T17:54:13Z
updated = 2026-11-29T18:49:39Z
evidence = ["evidence/W06/review.md", "evidence/W06/0089-tests-report.md", "evidence/W06/0089-implementation-report.md", "evidence/W06/review-2.md", "evidence/W06/check-non-gui-6ba4e1f.log"]
closed_reason = "Fixed at e245fbd, tests first (D-0051, D-0053); verified by the second review; every non-GUI check passes at 6ba4e1f."
+++

From the W06 review (`evidence/W06/review.md`, F1 and F4; must-fix); rule in D-0051. With the real tables,
`gikh to-english` writes `func init()` for a Mode B function named `שאפן` (which the build compiles as a
name), without a warning; `gikh to-yiddish` of that Mode B file rewrites the name into the keyword; with a
project lexicon holding unpointed words A→B writes `init`, `false`, `nil` and `verify` passes.

## Acceptance criteria

- Tests first, locked before the code, with a spelling table that holds a keyword variant: the five points
  of D-0051, each with a test; the reviewer's three reproductions as CLI steps of a check.
- A↔B never produces or reads a keyword through a spelling change; the five-app round trip stays byte-exact.
