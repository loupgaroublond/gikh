+++
id = "0011"
title = "Spike: GikhPlugin build-tool plugin and gikh transpile-for-build"
status = "done"
waypoint = "W01"
kind = "feature"
priority = 0
owner = "spike-w01 (opus)"
depends_on = []
created = 2026-11-28T03:30:00Z
updated = 2026-11-28T03:50:00Z
evidence = ["evidence/W01/check-screen-locked.log", "evidence/W01/spike-report.md", "evidence/W01/plugin-hello-run.log", "evidence/W01/plugin-error-build.log"]
closed_reason = "W01.4 and W01.7 pass in check.sh"
+++

Add the `GikhPlugin` build-tool plugin and `gikh transpile-for-build` to the root package, and
build `Spikes/plugin-hello/` and `Spikes/plugin-error/` per `Spikes/README.md`.

## Acceptance criteria

- W01.4 passes, and the `swift build` half of W01.7. Both are _(stop)_ criteria.
