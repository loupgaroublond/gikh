+++
id = "0029"
title = "Lexicon word lookup uses canonical equivalence"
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

From the W02 review (`evidence/W02/review.md`, finding S6).

`containsWord` compares with Swift `String` equality, so a presentation form matches its stored
form. Stored form is enforced at load, but callers passing unnormalized text get a match the
compiler would not.

## Acceptance criteria

- Lookups compare Unicode scalars, or every caller is shown to normalize first; locked test.
