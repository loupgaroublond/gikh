+++
id = "0101"
title = "No locked test covers D-0053 (official spelling inside a compound; the two lookup spellings)"
status = "done"
waypoint = "W08"
kind = "test"
priority = 1
owner = "tests-w06 (sonnet)"
depends_on = []
created = 2026-11-29T18:44:03Z
updated = 2026-11-29T21:50:58Z
evidence = ["evidence/W06/review-2.md", "evidence/W06/0101-tests-report.md", "evidence/W07/check-non-gui-afad4a2.log"]
closed_reason = "Twelve locked tests pin D-0053; each of the reviewer s two tampering experiments turns a test red (shown on a scratch copy). Passes at afad4a2."
+++

From the second W06 review (`evidence/W06/review-2.md`, R1). Removing the official spelling in A→B, or the
second lookup key in B→A, leaves all 425 tests and check W06.7 green; only check W06.2 notices, through the
real lexicon.

## Acceptance criteria

- Locked tests with their own tables: a compound name holding a word that is a keyword's variant is written
  pointed by A→B, passes `verify`, and comes back byte for byte; each of the two lookup spellings is needed
  (the reviewer's two tampering experiments turn a test red).
