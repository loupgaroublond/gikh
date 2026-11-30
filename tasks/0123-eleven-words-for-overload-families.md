+++
id = "0123"
title = "Eleven words so that no overload family an app uses is withheld"
status = "review"
waypoint = "W07"
kind = "translation"
priority = 2
owner = "orchestrator"
depends_on = []
created = 2026-11-30T17:30:00Z
updated = 2026-11-30T17:30:00Z
evidence = ["evidence/W07/0110-tests-report.md", "evidence/translations/families-words-report.md"]
closed_reason = ""
+++

## Acceptance criteria

- Suggested-tier (or candidates) entries for: parsing, comparator, criteria, indicators, maximum,
  neutral, ticks, modifiers, coordinate, kinds, edges. The canonical lexicon is not touched.
- `python3 -I scripts/checks/...` lexicon check passes with them; `gikh bridge --missing-words`
  lists none of them after the families are completed (D-0084 item 7).

## Notes

Six of the eleven (parsing, comparator, maximum, modifiers, coordinate, edges) were already in the
suggested tier since `fe33a75`; five are new. Prepared files:
`$CLAUDE_JOB_DIR/tmp/translate-d/lexicon/{suggested,candidates}.yaml` (SHA-256 `1e31f014…`,
`8a99ad8f…`, including task 0125's word), built on the task 0106 pair; they are copied in right after task 0106 merges, then
the library is regenerated with task 0110.
