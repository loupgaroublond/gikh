+++
id = "0026"
title = "Names accept invisible characters outside the design's ranges (U+061C, U+00AD, U+FEFF)"
status = "done"
waypoint = "W03"
kind = "decision"
priority = 1
owner = "tests-hardening (sonnet) wrote the tests; impl-hardening (opus) implemented"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T20:53:08Z
evidence = ["evidence/W02/followups-tests-report.md", "evidence/W02/followups-implementation-report.md", "evidence/W02/followups-swift-test.log"]
closed_reason = "Names reject every bidi control and default-ignorable character (D-0026); locked suite W02_11, check W02.11; 238 tests pass on the merged tree (orchestrator re-ran)"
+++

From the W02 review (`evidence/W02/review.md`, finding S1).

`validateName` rejects exactly the design doc's ranges plus LRM/RLM. U+061C (Arabic letter mark,
a bidi control), U+00AD (soft hyphen) and U+FEFF are accepted, and Swift treats a name containing
one as a different name. **Question for the user:** forbid these too? Default until answered:
forbid every Unicode default-ignorable and bidi-control character in names, as a reviewed change
to the locked W02.2 tests.

## Acceptance criteria

- Decision recorded; tests and implementation updated through the lock-change process.
