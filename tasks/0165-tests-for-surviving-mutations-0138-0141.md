+++
id = "0165"
title = "Tests that kill the mutations that survive the suites of tasks 0138 to 0141"
status = "open"
waypoint = "W09"
kind = "test"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T07:45:00Z
updated = 2026-12-02T07:45:00Z
evidence = ["evidence/W08/0138-0141-review.md"]
closed_reason = ""
+++

## Acceptance criteria

Review findings F3 and F5: `LexiconCheck.withoutCompilerNamedLabels` has no test (widening it to every label survives the suite); 8 of 16 mutations survive, one of them equivalent. Untested: D-0115 choice 4, the fallback class of an initializer rewrite, statics of a type nested in the extension.

- One test per surviving non-equivalent mutation, shown to fail under it (lane tests-0163).
