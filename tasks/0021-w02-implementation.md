+++
id = "0021"
title = "Implement W02: normalizer, lexicon loader, name maps, casing round trip, variants, lexicon check"
status = "in_progress"
waypoint = "W02"
kind = "feature"
priority = 0
owner = "impl-w02 (opus)"
depends_on = ["0020"]
created = 2026-11-28T04:20:00Z
updated = 2026-11-28T04:45:00Z
evidence = []
closed_reason = ""
+++

Fill in the `GikhCore` skeleton so the locked tests pass, without touching `Tests/`. Add Yams.
Re-check W01.4 and W01.5 after adding the dependency (fixtures resolve the root package).

## Acceptance criteria

- Checks W02.1–W02.8 pass; every earlier check still passes.
