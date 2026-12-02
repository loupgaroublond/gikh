+++
id = "0149"
title = "gikh to-hybrid on Mode A .swift inputs still converts with empty target facts"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 3
owner = ""
depends_on = ["0145"]
created = 2026-12-02T05:40:00Z
updated = 2026-12-02T05:40:00Z
evidence = ["evidence/W09/0145-impl-report.md"]
closed_reason = ""
+++

## Acceptance criteria

D-0118 item 3. `to-hybrid` computes the target facts only from `.gikh` inputs. Given Mode A
`.swift` files it converts with empty facts, silently.

- Decide whether a Mode A input is a use anyone has (the build converts Mode B); if not, say so
  in docs/b-to-c.md and have the command say it; if so, compute the facts for it, tests first.
