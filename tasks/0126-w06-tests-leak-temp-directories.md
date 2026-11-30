+++
id = "0126"
title = "The W06 tests never remove their temporary directories"
status = "open"
waypoint = "W06"
kind = "chore"
priority = 3
owner = ""
depends_on = []
created = 2026-11-30T21:45:00Z
updated = 2026-11-30T21:45:00Z
evidence = ["evidence/W00/parallel-builds-report.md"]
closed_reason = ""
+++

## Acceptance criteria

- `W06Support.temporaryDirectory` (a locked test helper) creates `$TMPDIR/gikh-w06*` and nothing
  removes it: 450 directories, 430 MB, were found on 2026-11-30. The helper removes what it
  creates, through a reviewed lock change, or a check script cleans up after the test run.
- Until then the orchestrator deletes `gikh-w06*` directories older than 90 minutes when the disk
  guard fires.
