+++
id = "0010"
title = "Spike: Yiddish module, target and type names (Spikes/names)"
status = "done"
waypoint = "W01"
kind = "feature"
priority = 0
owner = "spike-w01 (opus)"
depends_on = []
created = 2026-11-28T03:30:00Z
updated = 2026-11-28T03:50:00Z
evidence = ["evidence/W01/check-screen-locked.log", "evidence/W01/spike-report.md", "evidence/W01/names-build.log", "evidence/W01/names-run.log"]
closed_reason = "W01.1, W01.2, W01.3 pass in check.sh; module-name mechanism recorded in D-0014"
+++

Build `Spikes/names/` per `Spikes/README.md`. Model: opus (toolchain exploration with stop criteria).

## Acceptance criteria

- W01.1, W01.2, W01.3 pass. All three are _(stop)_ criteria.
