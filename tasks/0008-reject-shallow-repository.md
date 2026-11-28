+++
id = "0008"
title = "Lock verifier: fail on a shallow repository"
status = "in_progress"
waypoint = "W01"
kind = "chore"
priority = 3
owner = "prep-lockchg (opus) prepares; an independent reviewer signs off"
depends_on = []
created = 2026-11-28T03:20:00Z
updated = 2026-11-28T20:48:18Z
evidence = []
closed_reason = ""
+++

From the D-0012 sign-off review (`evidence/W00/review-6-d0012-signoff.md`): writing the HEAD
commit into `.git/shallow` makes it a history root, which hides earlier commits from the lock's
history rules until a waypoint tag exists. Not a blocker (same class as the accepted
history-rewrite residual; W00.6 catches it once the tag exists).

## Acceptance criteria

- `testlock.py verify` fails when `git rev-parse --is-shallow-repository` is true.
- Done as a reviewed lock change (decision entry, sign-off, `Lock-Change:` trailer).
