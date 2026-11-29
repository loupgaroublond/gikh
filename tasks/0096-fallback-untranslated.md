+++
id = "0096"
title = "Fallback: framework symbols whose words are missing stay unwrapped"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:07:53Z
updated = 2026-11-29T20:07:53Z
evidence = []
closed_reason = ""
+++

A selected symbol with a word missing from the lexicon (or ambiguous with no `senses` choice) gets no wrapper (`missing-words`/`ambiguous-words`/`keyword-word`). Today 39 symbols, words listed by `gikh bridge --missing-words`. Cleared by translations, not by code.

Class `untranslated` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- `gikh bridge --missing-words` prints nothing for the example selection.
- Every selected symbol is a manifest entry, `no-rename-needed`, or another fallback class.
