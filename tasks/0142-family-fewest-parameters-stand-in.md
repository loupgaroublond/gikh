+++
id = "0142"
title = "Overload families: the fewest-parameters stand-in lets a Yiddish call take a sibling beside a generic overload with fewer parameters"
status = "open"
waypoint = "W07"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0110"]
created = 2026-12-01T10:00:00Z
updated = 2026-12-01T10:00:00Z
evidence = ["evidence/W07/gen-round-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W07/gen-round-review.md` F2 (should-fix; reproduced in a constructed fixture with a non-literal argument; no such family is in today's library). D-0084 item 5 picks the overload with the fewest parameters of a shape as the one the others stand back for; a concrete, all-defaulted overload beside a generic one with fewer parameters then resolves silently to the sibling.

- Tests first, with the review's fixture. Decide the rule (D-0084 item 5 amended) and record it.
- A check or test that fails if a family of that kind enters the real manifest before the fix.
