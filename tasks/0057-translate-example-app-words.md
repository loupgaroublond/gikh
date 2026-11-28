+++
id = "0057"
title = "Draft suggestions for every word the example apps and their framework symbols use"
status = "done"
waypoint = "W09"
kind = "translation"
priority = 1
owner = "translator-apps (opus)"
depends_on = []
created = 2026-11-28T21:05:47Z
updated = 2026-11-28T22:22:30Z
evidence = ["evidence/translations/example-app-words-report.md"]
closed_reason = "All 845 words of the five apps and their framework symbols have an entry; 612 new suggestions; the lexicon loads with no conflicts; W02.9, W02.10, W03.7 and 238 tests pass on the merged tree (orchestrator ran them). All are suggestions awaiting the user (QUESTIONS.md C5)"
+++

From the English originals' `WORDS.md` and `SYMBOLS.md` (`evidence/W09/<app>/`): every word that has
no canonical or suggested entry gets a suggestion and candidates, so nothing stays English after
conversion. Acronyms and type names are drafted too and flagged for the user.

## Acceptance criteria

- Every listed word has an entry; the real lexicon loads with no conflicts; W02.9, W02.10, W03.7
  pass; the keyword table is unchanged.
