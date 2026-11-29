+++
id = "0077"
title = "Draft suggestions for the words module names still lack"
status = "done"
waypoint = "W07"
kind = "translation"
priority = 0
owner = "translator-modules (opus)"
depends_on = []
created = 2026-11-29T01:58:36Z
updated = 2026-11-29T02:06:33Z
evidence = ["evidence/translations/module-name-words-report.md"]
closed_reason = "11 suggestions; all 18 framework and module names convert to Yiddish and back exactly; the lexicon loads with no conflicts and W02.9, W02.10, W03.7 pass on the merged tree (orchestrator ran them). Suggestions awaiting the user (QUESTIONS.md C6)"
+++

From the W06 and W07 designs. The five apps convert completely except for three module names:
`ArgumentParser`, `UniformTypeIdentifiers`, `AppKit`. Missing lookup keys: `parser`, `uniform`,
`identifiers`, `kit`. The W07 design also listed `swift`, `core`, `graphics`, `observation`, `UI`,
`charts` for the wrapper modules' names: check which of those the 612-word draft already covers and
draft the rest, plus the words of the `ObjectiveC` and `Symbols` module names (D-0040).

## Acceptance criteria

- Suggestions and candidates for each (never canonical); the lexicon loads with no conflicts;
  `gikh bridge --missing-words`, once it exists, reports none for module names.
