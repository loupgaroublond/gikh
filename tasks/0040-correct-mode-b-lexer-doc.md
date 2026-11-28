+++
id = "0040"
title = "Correct docs/mode-b-lexer.md where the implementation settled a contradiction"
status = "done"
waypoint = "W04"
kind = "chore"
priority = 2
owner = "tests-hardening (sonnet) wrote the tests; impl-hardening (opus) implemented"
depends_on = []
created = 2026-11-28T06:35:07Z
updated = 2026-11-28T20:53:08Z
evidence = ["evidence/W02/followups-tests-report.md", "evidence/W02/followups-implementation-report.md", "evidence/W02/followups-swift-test.log"]
closed_reason = "docs/mode-b-lexer.md states what the implementation does for D-0025 points 1-6; doc only; 238 tests pass on the merged tree (orchestrator re-ran)"
+++

From the W03 review (`evidence/W03/review.md`, M1 items 2 and 3); see D-0025.

§3.2 lists variation selectors as operator continuations while §4.1 forbids default-ignorable
characters in code; and the marker rule's "an error if deleting it would join two tokens"
contradicts a marker after a string's opening quote being string text.

## Acceptance criteria

- The doc states what the implementation does (D-0025 points 1–6), with no change of meaning.
