+++
id = "0176"
title = "gikh bridge --lexicon-check does not notice a key-path-roots row whose Yiddish name drifted"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 3
owner = ""
depends_on = []
created = 2026-12-02T17:10:00Z
updated = 2026-12-02T17:10:00Z
evidence = ["evidence/W09/0156-impl-report.md"]
closed_reason = ""
+++

## Acceptance criteria

- A `key-path-roots:` row whose Yiddish name is no longer dictionary 2's name for that API is reported by `gikh bridge --lexicon-check`; a test pins it (D-0135 choice 7). Today such a row is inert, never wrong.
