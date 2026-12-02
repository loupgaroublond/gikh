+++
id = "0165"
title = "Tests that kill the mutations that survive the suites of tasks 0138 to 0141"
status = "done"
waypoint = "W09"
kind = "test"
priority = 2
owner = "tests-0163"
depends_on = []
created = 2026-12-02T07:45:00Z
updated = 2026-12-02T07:45:00Z
evidence = ["evidence/W08/0138-0141-review.md", "evidence/W08/0163-tests-report.md", "evidence/W08/0163-mutations.tsv"]
closed_reason = "The locked tests of D-0126 kill every surviving non-equivalent mutation of the review (M5, M5b, M7, M13, M14)."
+++

## Acceptance criteria

Review findings F3 and F5: `LexiconCheck.withoutCompilerNamedLabels` has no test (widening it to every label survives the suite); 8 of 16 mutations survive, one of them equivalent. Untested: D-0115 choice 4, the fallback class of an initializer rewrite, statics of a type nested in the extension.

- One test per surviving non-equivalent mutation, shown to fail under it (lane tests-0163).

## Notes

2026-12-02T07:49:00Z: the tests are locked (D-0126) and pass at the head; each kills its mutation.
