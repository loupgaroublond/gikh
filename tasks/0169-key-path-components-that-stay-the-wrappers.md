+++
id = "0169"
title = "Key-path components that still name the wrapper after task 0156: list them, close what can be closed"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0156"]
created = 2026-12-02T07:55:00Z
updated = 2026-12-16T14:40:00Z
evidence = ["evidence/W09/0169-report.md", "evidence/W09/0169-review.md"]
closed_reason = "D-0171: reported, not restored; the compiler-index route is task 0226"
+++

D-0127 choice 5 and limits: where the root of a key path cannot be told from the text, the component stays Yiddish and the key path is the wrapper's, unreported. Known: `\\.count` in cli and charts.

## Acceptance criteria

- Every such component in the five apps is listed (a report class or `gikh audit`), so it is not silent.
- Close what target facts can close (members declared in extensions; `\\Own.member` through `TargetFacts.properties`); the rest is a documented limit with its reasoning.
