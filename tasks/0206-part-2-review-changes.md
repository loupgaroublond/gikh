+++
id = "0206"
title = "Part 2 of the spelling pass: the changes its review requires before merge"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/W09/0212-review.md"]
closed_reason = "merged and locked, D-0165"
+++

## Acceptance criteria

Review `evidence/W09/0189-review.md`; D-0158. Held tests first, then the fixes; part 2 is merged and locked after.

- F1: a name written like a compound entry never silently becomes that entry (local and global names, first run).
- F2 as decided in D-0158 items 1 and 2: the build refuses a non-official last letter; `fmt` never joins two names.
- The removal line for a word after `#` is printed once.
- Docs: `open` is not called contextual where the check treats it as reserved; the design document does not say "and for acronyms" unless a decision says so (D-0153 item 2 does: cite it or drop the phrase).
- Tests for the surviving mutants m04, m06, m07, m09, m24, m29.

## Notes

Not started.
