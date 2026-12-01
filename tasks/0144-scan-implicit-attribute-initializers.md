+++
id = "0144"
title = "scan does not see the initializers a property-wrapper attribute calls (the index marks them implicit)"
status = "open"
waypoint = "W08"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0139"]
created = 2026-12-01T12:40:00Z
updated = 2026-12-01T12:40:00Z
evidence = ["evidence/W07/gen2-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W07/gen2-tests-report.md` §3 (cause 1) and §11 item 7. `@Option var top = 3` calls
`Option.init(wrappedValue:…)`; the index records that reference as implicit, and `gikh scan` leaves
implicit references out, so the two ArgumentParser initializers the cli needs were never reported
as missing from the selection (task 0139 selects them by hand).

- Tests first. `gikh scan` reports the initializer a property-wrapper attribute calls (and, if the
  same holds, a result-builder's and a macro's), so a missing wrapper shows as a `+` line.
- The W08 goldens change with it under a reviewed lock change.
