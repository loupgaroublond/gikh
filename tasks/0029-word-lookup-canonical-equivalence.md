+++
id = "0029"
title = "Lexicon word lookup uses canonical equivalence"
status = "done"
waypoint = "W03"
kind = "bug"
priority = 2
owner = "tests-hardening (sonnet) wrote the tests; impl-hardening (opus) implemented"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T20:53:08Z
evidence = ["evidence/W02/followups-tests-report.md", "evidence/W02/followups-implementation-report.md", "evidence/W02/followups-swift-test.log"]
closed_reason = "Lexicon lookups compare Unicode scalars (D-0026); locked suite W02_14, check W02.14; 238 tests pass on the merged tree (orchestrator re-ran)"
+++

From the W02 review (`evidence/W02/review.md`, finding S6).

`containsWord` compares with Swift `String` equality, so a presentation form matches its stored
form. Stored form is enforced at load, but callers passing unnormalized text get a match the
compiler would not.

## Acceptance criteria

- Lookups compare Unicode scalars, or every caller is shown to normalize first; locked test.
