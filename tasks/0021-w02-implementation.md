+++
id = "0021"
title = "Implement W02: normalizer, lexicon loader, name maps, casing round trip, variants, lexicon check"
status = "done"
waypoint = "W02"
kind = "feature"
priority = 0
owner = "impl-w02 (opus)"
depends_on = ["0020"]
created = 2026-11-28T04:20:00Z
updated = 2026-11-28T06:00:00Z
evidence = ["evidence/W02/check.log", "evidence/W02/review.md", "evidence/W02/implementation-report.md", "evidence/W02/swift-test.log"]
closed_reason = "W02.0-W02.9 pass in check.sh; reviewer found the implementation honest"
+++

Fill in the `GikhCore` skeleton so the locked tests pass, without touching `Tests/`. Add Yams.
Re-check W01.4 and W01.5 after adding the dependency (fixtures resolve the root package).

## Acceptance criteria

- Checks W02.1–W02.8 pass; every earlier check still passes.
