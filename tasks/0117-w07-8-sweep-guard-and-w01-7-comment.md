+++
id = "0117"
title = "W07.8: fail when a failed sweep build yields no error line; W01.7's comment on NO_COLOR"
status = "open"
waypoint = "W09"
kind = "chore"
priority = 2
owner = ""
depends_on = ["0111"]
created = 2026-11-30T07:10:00Z
updated = 2026-11-30T07:10:00Z
evidence = ["evidence/W00/review-18-d0076.md"]
closed_reason = ""
+++

From lock-change review 18 (D-0076). Both are changes to locked scripts: reviewed lock changes.

## Acceptance criteria

- W07.8 records the exit status of both sweep builds and fails when a build failed but no
  parsable `error:` line was found, so the sweep cannot pass over nothing whatever the cause.
- Step 3 of W07.8 no longer counts an `@autoclosure` last parameter as a trailing closure, and its
  header (lines 27 to 28) describes the rule of D-0074 item 4 (review 17, optional points).
- W01.7's comment that `NO_COLOR` is "deliberately not set" is corrected.
