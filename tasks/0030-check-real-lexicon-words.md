+++
id = "0030"
title = "Run the lexicon check and keyword map on the real lexicon in check.sh"
status = "done"
waypoint = "W03"
kind = "test"
priority = 1
owner = "tests-hardening (sonnet) wrote the tests; impl-hardening (opus) implemented"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T20:53:08Z
evidence = ["evidence/W02/followups-tests-report.md", "evidence/W02/followups-implementation-report.md", "evidence/W02/followups-swift-test.log"]
closed_reason = "Check W02.10 runs the lexicon check and the keyword table on the real lexicon; shown failing on four broken copies; 238 tests pass on the merged tree (orchestrator re-ran)"
+++

From the W02 review (`evidence/W02/review.md`, finding S7).

W02.9 only loads the real `lexicon/`. Nothing in `check.sh` runs the lexicon check (W02.8's
machinery) or builds the keyword name map from the real files. Both pass today in the reviewer's
probe.

## Acceptance criteria

- A check fails when a real dictionary word is in neither canonical nor suggested, or when the
  real keyword entries collide.
