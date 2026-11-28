+++
id = "0038"
title = "Add `nonsending` to the keyword list (lock change)"
status = "in_progress"
waypoint = "W04"
kind = "bug"
priority = 2
owner = "prep-lockchg (opus) prepares; an independent reviewer signs off"
depends_on = []
created = 2026-11-28T06:18:54Z
updated = 2026-11-28T20:48:18Z
evidence = []
closed_reason = ""
+++

`nonsending` (in `nonisolated(nonsending)`, Swift 6.2) is a contextual keyword, but it is not in
`SwiftKeywords.all`, and a locked W03.1 test pins that list at 114 spellings. The drafted
suggestion אומשיקנדיק had `keyword: true`, which made the real keyword table impossible to
generate; the flag was removed so the word stays in the lexicon as an ordinary word.

## Acceptance criteria

- `SwiftKeywords.all` gains `nonsending` and the pinned count changes through the reviewed
  lock-change process; the suggestion gets its `keyword: true` back; W03.7 still passes.
