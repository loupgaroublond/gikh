+++
id = "0124"
title = "Lock change: an override whose label has no internal name gets the English label inserted"
status = "in_progress"
waypoint = "W09"
kind = "test"
priority = 2
owner = "reviewer-locks"
depends_on = []
created = 2026-11-30T17:40:00Z
updated = 2026-11-30T17:40:00Z
evidence = ["evidence/W09/btoc-tests-report.md"]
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
