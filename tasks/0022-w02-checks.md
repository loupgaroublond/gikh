+++
id = "0022"
title = "Checks W02.1–W02.8 in scripts/checks"
status = "review"
waypoint = "W02"
kind = "test"
priority = 1
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0020"]
created = 2026-11-28T04:20:00Z
updated = 2026-11-28T04:45:00Z
evidence = []
closed_reason = ""
+++

One check per criterion, each running that criterion's test suite with `swift test --filter`
and failing if no test ran. Plus a check that the real `lexicon/` loads cleanly.
