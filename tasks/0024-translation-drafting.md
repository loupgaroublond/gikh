+++
id = "0024"
title = "Background translation drafting into suggested and candidates"
status = "done"
waypoint = "W02"
kind = "translation"
priority = 3
owner = "translator (opus)"
depends_on = ["0021"]
created = 2026-11-28T04:20:00Z
updated = 2026-11-28T06:40:00Z
evidence = ["evidence/translations/keywords-report.md"]
closed_reason = "Keyword round drafted: 66 suggestions, 129 candidates; lexicon check clean. Later rounds (example-app words) get their own tasks."
+++

Start the standing translation-drafting agent once the loader can validate its output: Swift's
remaining keywords first, then the words the example apps need. It writes only
`lexicon/suggested.yaml` and `lexicon/candidates.yaml`, with origin, register, etymology and
alternatives for each candidate. Never canonical; nothing may claim approval.
