+++
id = "0027"
title = "Project dictionary accepts Latin text as a name's Yiddish"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 1
owner = "tests-hardening (sonnet) wrote the tests; impl-hardening (opus) implemented"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T20:53:08Z
evidence = ["evidence/W02/followups-tests-report.md", "evidence/W02/followups-implementation-report.md", "evidence/W02/followups-swift-test.log"]
closed_reason = "A Latin letter in a project entry's Yiddish fails loading (D-0026); locked suite W02_12, check W02.12; 238 tests pass on the merged tree (orchestrator re-ran)"
+++

From the W02 review (`evidence/W02/review.md`, finding S2).

`yiddish: TripStore` loads from `לעקסיקאן.yaml` and the lexicon check does not flag it: a
passthrough by another route, which the design forbids.

## Acceptance criteria

- A project entry whose Yiddish contains Latin letters is rejected or reported as untranslated,
  with a locked test.
