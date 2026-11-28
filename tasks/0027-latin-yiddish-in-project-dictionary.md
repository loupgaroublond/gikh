+++
id = "0027"
title = "Project dictionary accepts Latin text as a name's Yiddish"
status = "open"
waypoint = "W06"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-11-28T05:50:00Z
updated = 2026-11-28T05:50:00Z
evidence = []
closed_reason = ""
+++

From the W02 review (`evidence/W02/review.md`, finding S2).

`yiddish: TripStore` loads from `לעקסיקאן.yaml` and the lexicon check does not flag it: a
passthrough by another route, which the design forbids.

## Acceptance criteria

- A project entry whose Yiddish contains Latin letters is rejected or reported as untranslated,
  with a locked test.
