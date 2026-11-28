+++
id = "0024"
title = "Background translation drafting into suggested and candidates"
status = "in_progress"
waypoint = "W02"
kind = "translation"
priority = 3
owner = "translator (opus)"
depends_on = ["0021"]
created = 2026-11-28T04:20:00Z
updated = 2026-11-28T06:10:00Z
evidence = []
closed_reason = ""
+++

Start the standing translation-drafting agent once the loader can validate its output: Swift's
remaining keywords first, then the words the example apps need. It writes only
`lexicon/suggested.yaml` and `lexicon/candidates.yaml`, with origin, register, etymology and
alternatives for each candidate. Never canonical; nothing may claim approval.
