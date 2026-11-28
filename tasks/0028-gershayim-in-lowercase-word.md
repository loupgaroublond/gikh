+++
id = "0028"
title = "A lower-case English entry may have ״ in its Yiddish"
status = "done"
waypoint = "W03"
kind = "bug"
priority = 2
owner = "tests-hardening (sonnet) wrote the tests; impl-hardening (opus) implemented"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T20:53:08Z
evidence = ["evidence/W02/followups-tests-report.md", "evidence/W02/followups-implementation-report.md", "evidence/W02/followups-swift-test.log"]
closed_reason = "A lower-case word entry may not contain a gershayim (D-0026); locked suite W02_13, check W02.13; 238 tests pass on the merged tree (orchestrator re-ran)"
+++

From the W02 review (`evidence/W02/review.md`, finding S5).

The format lets an ordinary (lower-case) word carry an internal ״, which the design reserves for
acronyms written in capitals.

## Acceptance criteria

- The loader rejects it, or the format doc says why it is allowed; locked test either way.
