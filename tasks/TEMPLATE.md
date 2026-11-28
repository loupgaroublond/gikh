+++
id = "0000"
title = "Short imperative title"
status = "open"            # open | in_progress | blocked | review | done | wontfix
waypoint = "W00"           # W00–W08, W09a–W09e, W10–W12
kind = "feature"           # feature | test | bug | fallback | translation | decision | chore
priority = 2               # 0 highest
owner = ""                 # agent label + model, e.g. "worker-lexer (sonnet)"
depends_on = []            # task ids
created = 2026-11-28T00:00:00Z
updated = 2026-11-28T00:00:00Z
evidence = []              # paths to logs, screenshots, command output proving done
closed_reason = ""
+++

What needs doing.

## Acceptance criteria

- Which check IDs (`W00.1`) or observable results prove this is done.

## Notes

Copy this file to `tasks/NNNN-short-slug.md`. `scripts/validate_tasks.py` checks every task file;
a `done` task needs `evidence` paths that exist, and a `wontfix` task also needs `closed_reason`.
