+++
id = "0122"
title = "The ParseStrategy.iso8601 wrappers forward to ParseableFormatStyle.iso8601"
status = "open"
waypoint = "W07"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-30T17:30:00Z
updated = 2026-11-30T17:30:00Z
evidence = ["evidence/W07/0110-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

- Each generated wrapper forwards to its own original declaration. The two `ParseStrategy.iso8601`
  wrappers (Date and DateComponents) today resolve to the `ParseableFormatStyle` member, because
  their originals are `@_disfavoredOverload` (finding F-A of the 0110 tests report).
- A check compares every wrapper's forwarded declaration with its own original (by USR or
  interface position), for the whole library, not only this pair. Tests first.
