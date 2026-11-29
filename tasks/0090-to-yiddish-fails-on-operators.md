+++
id = "0090"
title = "gikh to-yiddish exits 1 on any operator declaration or non-ASCII declaration name"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 1
owner = "tests-w06 (sonnet), then impl-w06 (opus)"
depends_on = []
created = 2026-11-29T17:54:13Z
updated = 2026-11-29T18:49:39Z
evidence = ["evidence/W06/review.md", "evidence/W06/0089-tests-report.md", "evidence/W06/0089-implementation-report.md", "evidence/W06/review-2.md"]
closed_reason = "Fixed at e245fbd with task 0089, tests first (D-0051 item 6); verified by the second review."
+++

From the W06 review (F2; should-fix); rule in D-0051 item 6. `static func == (left:right:)` or `let café = 1`
makes A→B ask for a project dictionary entry that cannot be written (`invalid signature`), so the command
exits 1 with or without `--project`. The `.gikh` output itself is right and round-trips.

## Acceptance criteria

- Tests first: no dictionary-3 entry is asked for an operator, or for a name A→B left exactly as written;
  `to-yiddish` exits 0 on both examples and the round trip is byte-exact.
