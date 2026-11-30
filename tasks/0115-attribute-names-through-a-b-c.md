+++
id = "0115"
title = "Check @available and other attribute names through A→B→C with the real tables"
status = "open"
waypoint = "W09"
kind = "chore"
priority = 1
owner = ""
depends_on = []
created = 2026-11-30T06:30:00Z
updated = 2026-11-30T06:30:00Z
evidence = ["evidence/W06/0091-tests-report.md"]
closed_reason = ""
+++

From the tests author of task 0091 (report §7 item 1). With a lexicon that has `available`, A→B
writes `@פאראן(…)`, and with the fixture tables B→C kept `@פאראן(…)` in Mode C, which Swift would
refuse as an unknown attribute. Not checked with the real dictionary 5.

## Acceptance criteria

- Every attribute name the five example apps and the Swift grammar use (`@available`, `@main`,
  `@MainActor`, `@discardableResult`, `@escaping`, `@Sendable`, `@objc`, `@State` and the other
  property wrappers, …) goes through A→B→C with the real lexicon and dictionaries and compiles;
  each failure becomes a test and a fix or a fallback task.
- The general case of a Mode B name that contains a keyword's word (report §7 item 2) is checked
  against D-0051.

- From the 0091 review (N-2): `@_spi_available` takes platform names too; include it.
