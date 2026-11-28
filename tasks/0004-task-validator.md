+++
id = "0004"
title = "Task files: template and validator"
status = "done"
waypoint = "W00"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0002"]
created = 2026-11-28T02:20:00Z
updated = 2026-11-28T03:20:00Z
evidence = ["evidence/W00/check-pre-tag.log"]
closed_reason = "Checks pass on the committed tree; independent reviewer agreed (evidence/W00/review-6-d0012-signoff.md)"
+++

`tasks/TEMPLATE.md` and `scripts/validate_tasks.py`. The validator confirms every file in `tasks/`
has TOML frontmatter with all required fields and valid values, that a `done` task has evidence,
and that every evidence path exists (D-0004 covers the template).

## Acceptance criteria

- W00.4 passes (real `tasks/` validates; validator self-test rejects a missing field, an invalid
  status, a `done` task with no evidence and a missing evidence path).
