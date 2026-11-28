+++
id = "0013"
title = "Spike: xcodegen apps from .gikh sources (hello, error, Yiddish names)"
status = "blocked"
waypoint = "W01"
kind = "feature"
priority = 0
owner = "spike-w01 (opus)"
depends_on = ["0011"]
created = 2026-11-28T03:30:00Z
updated = 2026-11-28T03:50:00Z
evidence = []
closed_reason = ""
+++

Build `Spikes/xcode-hello/`, `Spikes/xcode-error/` and `Spikes/xcode-yiddish/` per
`Spikes/README.md`, each with its `build.sh`.

## Acceptance criteria

- W01.6, the `xcodebuild` half of W01.7, and W01.8 pass. All are _(stop)_ criteria.

## Blocked

Both apps build, launch and stay up 10 seconds; W01.7's xcodebuild half passes. W01.6 and W01.8
fail only at the screenshot: the Mac's screen is locked (`evidence/W01/check-screen-locked.log`).
Needs the user to unlock the Mac and keep the display awake, then `scripts/check.sh`.
