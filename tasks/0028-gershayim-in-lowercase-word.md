+++
id = "0028"
title = "A lower-case English entry may have ״ in its Yiddish"
status = "in_progress"
waypoint = "W03"
kind = "bug"
priority = 2
owner = "tests-hardening (sonnet), then an implementer"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T20:40:24Z
evidence = []
closed_reason = ""
+++

From the W02 review (`evidence/W02/review.md`, finding S5).

The format lets an ordinary (lower-case) word carry an internal ״, which the design reserves for
acronyms written in capitals.

## Acceptance criteria

- The loader rejects it, or the format doc says why it is allowed; locked test either way.
