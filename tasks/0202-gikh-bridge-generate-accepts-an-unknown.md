+++
id = "0202"
title = "gikh bridge --generate accepts an unknown option and writes the library"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- `gikh bridge --generate --no-such-option` is refused with a usage error and writes nothing. Today it generates and writes, so every run of check W08.4 rewrites the wrapper library in the tree.
- Held test first.

## Notes

Found by lane sdk273, `evidence/W09/0201-sdk-report.md`.
