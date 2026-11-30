+++
id = "0111"
title = "A check's result depends on the caller's colour settings"
status = "done"
waypoint = "W04"
kind = "bug"
priority = 1
owner = "colour-0111 (opus); reviewed by reviewer-locks"
depends_on = []
created = 2026-11-30T05:35:00Z
updated = 2026-11-30T05:35:00Z
evidence = ["evidence/W04/0016-implementation-report.md", "evidence/W00/review-18-d0076.md", "evidence/W04/0111-report.md"]
closed_reason = "D-0076 applied. Follow-ups moved to task 0117."
+++

The implementer of task 0016 found that the locked `scripts/checks/W04.10.sh` fails in a shell
with `TERM=xterm-ghostty`, `COLORTERM=truecolor` and no `NO_COLOR`: the build passes
`-color-diagnostics`, the error line carries ANSI codes, and the script's `: error: ` match
misses it. With `NO_COLOR=1` it passes. `TERM=dumb` did not help. The orchestrator's check runs
have set `NO_COLOR=1` by habit, which hid this.

## Acceptance criteria

- It is known exactly when the compiler output is coloured (which tool decides, from which
  variables or file descriptors), with the experiment recorded.
- Every check gives the same result whatever `TERM`, `COLORTERM`, `NO_COLOR`, `CLICOLOR_FORCE`
  hold, run through `scripts/check.sh` or directly. Other checks that match compiler diagnostics
  are surveyed, not only W04.10.
- The change to locked files is a reviewed lock change with a DECISIONS entry.
