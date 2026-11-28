+++
id = "0038"
title = "Add `nonsending` to the keyword list (lock change)"
status = "done"
waypoint = "W04"
kind = "bug"
priority = 2
owner = "prep-lockchg (opus) prepared; reviewer-lockchg (opus) signed off"
depends_on = []
created = 2026-11-28T06:18:54Z
updated = 2026-11-28T21:10:25Z
evidence = ["evidence/W00/review-7-d0028-d0029.md"]
closed_reason = "nonsending is the 115th keyword spelling; reviewed lock change D-0029; 238 tests pass and W03.1, W03.7 pass on the merged tree at 0b1d36e (orchestrator ran them)"
+++

`nonsending` (in `nonisolated(nonsending)`, Swift 6.2) is a contextual keyword, but it is not in
`SwiftKeywords.all`, and a locked W03.1 test pins that list at 114 spellings. The drafted
suggestion אומשיקנדיק had `keyword: true`, which made the real keyword table impossible to
generate; the flag was removed so the word stays in the lexicon as an ordinary word.

## Acceptance criteria

- `SwiftKeywords.all` gains `nonsending` and the pinned count changes through the reviewed
  lock-change process; the suggestion gets its `keyword: true` back; W03.7 still passes.
