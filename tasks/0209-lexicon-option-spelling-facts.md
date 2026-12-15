+++
id = "0209"
title = "Commands given a lexicon directory use that lexicon's spelling facts"
status = "open"
waypoint = "W09"
kind = "feature"
priority = 3
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- `fmt`, `verify`, `transpile-for-build`, `compile` and the build plugin accept the lexicon directory `to-yiddish --lexicon` accepts, and read non-final marks from it, so that no command refuses what another wrote.
- From `evidence/W09/0189-impl-report.md` and `evidence/W09/0206-impl-report.md`; the limit is stated in `docs/a-to-b.md` section 8.

## Notes

D-0159. Not started.
