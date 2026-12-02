+++
id = "0152"
title = "The Yiddish viewer does not build: Support/Info.plist is looked for under .build/xcode"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T05:20:00Z
updated = 2026-12-02T05:20:00Z
evidence = ["evidence/W09/apps-checks-first-run.log"]
closed_reason = ""
+++

## Acceptance criteria

Check W09e.7: `Build input file cannot be found: 'Examples/viewer/.build/xcode/Support/Info.plist'`. `Examples/viewer/project.yml` names `Support/Info.plist`, the file is at `Examples/viewer/Support/Info.plist`, and the locked `scripts/examples/build.sh` generates the project under `.build/xcode`.

- Find how the other four apps get their Info.plist and why the viewer differs (it is the only one with a file of its own); fix `Examples/viewer/project.yml` (not locked). If only `build.sh` can fix it, propose a lock change with its reasoning.
- W09e.7 gets past this point.
