+++
id = "0012"
title = "Spike: gikh compile stub (Spikes/compile-hello)"
status = "done"
waypoint = "W01"
kind = "feature"
priority = 1
owner = "spike-w01 (opus)"
depends_on = ["0011"]
created = 2026-11-28T03:30:00Z
updated = 2026-11-28T03:50:00Z
evidence = ["evidence/W01/check-screen-locked.log", "evidence/W01/compile-hello.log"]
closed_reason = "W01.5 passes in check.sh"
+++

Add the `gikh compile <file.gikh> -o <executable>` stub and `Spikes/compile-hello/`.

## Acceptance criteria

- W01.5 passes.
