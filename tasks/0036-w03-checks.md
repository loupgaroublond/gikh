+++
id = "0036"
title = "Checks W03.1–W03.7 in scripts/checks"
status = "done"
waypoint = "W03"
kind = "test"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0034"]
created = 2026-11-28T07:10:00Z
updated = 2026-11-28T09:20:00Z
evidence = ["evidence/W03/check.log", "evidence/W03/review.md"]
closed_reason = "Checks run the suites they claim; W03.7 shown to be a real staleness check"
+++

One check per criterion running its suite, plus W03.7: the compiled keyword table is current
with `lexicon/` (also covers task 0030).
