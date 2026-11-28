+++
id = "0003"
title = "Test lock: Tests/tests.lock manifest and verifier"
status = "done"
waypoint = "W00"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0002"]
created = 2026-11-28T02:20:00Z
updated = 2026-11-28T03:20:00Z
evidence = ["evidence/W00/check-pre-tag.log", "evidence/W00/W00.3-edited-locked-test-demo.log"]
closed_reason = "Checks pass on the committed tree; independent reviewer agreed (evidence/W00/review-6-d0012-signoff.md)"
+++

Everything under `Tests/` is checksummed in `Tests/tests.lock`. `scripts/testlock.py verify`
enforces the checksums and the commit rules in D-0003.

## Acceptance criteria

- W00.3 passes (real manifest verifies; verifier self-test rejects an edited, an unlocked and a
  missing file).
- Demonstration: editing a locked test file without updating the manifest makes `check.sh` fail;
  the log is saved (`evidence/W00/W00.3-edited-locked-test-demo.log`); the edit is reverted.
