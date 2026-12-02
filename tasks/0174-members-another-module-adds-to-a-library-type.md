+++
id = "0174"
title = "A member another English module adds to a library type is silently bypassed in Mode C"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T13:36:00Z
updated = 2026-12-02T13:36:00Z
evidence = ["evidence/W08/0171-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Found by tests-0171 (probes m1 to m5, `evidence/W08/0171-probes/`): an English Swift module of the project that adds a member to a library type, with labels of no variadic entry, is silently bypassed in every call form when a wrapped member has the same Yiddish spelling.

- Establish exactly when (which members, which lookups); tests first; covered, refused, or a documented limit with the reasoning. Before `w09-done` at least the limit is documented.
