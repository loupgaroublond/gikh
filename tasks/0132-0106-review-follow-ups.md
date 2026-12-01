+++
id = "0132"
title = "Follow-ups of the 0106 review: unit tests of the type probe; the Latin-letter list"
status = "open"
waypoint = "W07"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0106"]
created = 2026-12-01T03:40:00Z
updated = 2026-12-01T03:40:00Z
evidence = ["evidence/W07/0106-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W07/0106-review.md` (should-fix and notes).

- Unit tests of the probe's pure functions (assignments, replacingDoubles, correction, the manifest round trip); the review lists them. The swiftc error parser moves into GikhCore so it can be tested. Tests first.
- Note: for an overloaded `init` the probe cannot tell which overload type-checked; record the limit in docs/bibliotek-generator.md or close it.
- Note: the Latin-letter list misses U+1D400–1D7FF and does not refuse other scripts; decide and pin.
