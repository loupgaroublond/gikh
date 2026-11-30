+++
id = "0123"
title = "Eleven words so that no overload family an app uses is withheld"
status = "in_progress"
waypoint = "W07"
kind = "translation"
priority = 2
owner = "translate-d (opus)"
depends_on = []
created = 2026-11-30T17:30:00Z
updated = 2026-11-30T17:30:00Z
evidence = ["evidence/W07/0110-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

- Suggested-tier (or candidates) entries for: parsing, comparator, criteria, indicators, maximum,
  neutral, ticks, modifiers, coordinate, kinds, edges. The canonical lexicon is not touched.
- `python3 -I scripts/checks/...` lexicon check passes with them; `gikh bridge --missing-words`
  lists none of them after the families are completed (D-0084 item 7).
