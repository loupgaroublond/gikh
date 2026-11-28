+++
id = "0032"
title = "Decide whether Spikes/ fixtures go under the lock"
status = "done"
waypoint = "W03"
kind = "chore"
priority = 3
owner = "prep-lockchg (opus) prepared; reviewer-lockchg (opus) refused once, then signed off"
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T22:19:20Z
evidence = ["evidence/W00/review-7-d0028-d0029.md", "evidence/W00/review-8-d0028.md"]
closed_reason = "Spikes/ is a lock root: 24 files locked; build output directly inside a fixture is excluded (reviewed lock change D-0028); the new and the w03-done verifiers both verify 182 entries; W00.3 passes"
+++

From the W02 review (`evidence/W02/review.md`, finding S3).

`Spikes/` fixtures are what the W01 checks judge, but they are not checksum-locked, so a later
commit could weaken a fixture. The W01 checks assert the contract's structure, which limits
that.

## Acceptance criteria

- Either `Spikes/` is added to the lock's roots (a reviewed change to `testlock.py`), or a
  decision records why not.

The tag reviewer (`evidence/W01/tag-review.md`, M1) asks for this before the next waypoint is tagged:
do it before `w04-done` (D-0027).
