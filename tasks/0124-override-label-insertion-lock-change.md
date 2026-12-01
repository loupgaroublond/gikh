+++
id = "0124"
title = "Lock change: an override whose label has no internal name gets the English label inserted"
status = "review"
waypoint = "W09"
kind = "test"
priority = 2
owner = "orchestrator"
depends_on = []
created = 2026-11-30T17:40:00Z
updated = 2026-12-01T03:25:00Z
evidence = ["evidence/W09/btoc-tests-report.md", "evidence/W00/review-19-d0085.md", "evidence/W09/btoc-build-and-tests-4e2b43f.log"]
closed_reason = ""
+++

## Acceptance criteria

- The locked fixture `Tests/Fixtures/T0104/override.expected` line 20 pins D-0071 item 6
  (`override func רוק(צו: Int) {}`, left Yiddish). D-0082 item 1 amends that rule: the expected
  Mode C becomes `override func move(to צו: Int) {}`. The header comment of
  `Tests/GikhCoreTests/T0104_OverrideFallback.swift` states the new rule.
- The change is reviewed (reviewer-locks), recorded as D-0085 with `Reviewed by`, and lands in the
  same merge as the W09 B→C implementation that makes it pass, with `Lock-Change: D-0085`
  trailers and a relock. Until then the implementer keeps the old override behaviour.
- Prepared files: `$CLAUDE_JOB_DIR/tmp/lockchange-d0085/`.

## 2026-12-01: merged, waiting for the independent review

Merged with the W09 B→C work at `4e2b43f` (D-0085 applied, D-0096). The orchestrator's own run there: 859 tests in 120 suites pass, the held suites of this task among them.
