+++
id = "0166"
title = "B→C: T.init(…) and the module-qualified initializer call under rule B; the label that comes out as the keyword for"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 3
owner = ""
depends_on = []
created = 2026-12-02T07:45:00Z
updated = 2026-12-02T07:45:00Z
evidence = ["evidence/W08/0138-0141-review.md"]
closed_reason = ""
+++

## Acceptance criteria

Review findings F2 and N4: only the bare callee is covered by task 0140's rule; `T.init(…)`, the module-qualified call, implicit `.init` and an own alias give compile errors in Mode C (loud, not silent). A compound-name reference whose label is the Yiddish of `for` comes out as the keyword.

- Either covered, tests first, or added to the documented limits of `docs/b-to-c.md` with the diagnostic the user sees.

2026-12-16: done with the twin's merge (D-0189).
