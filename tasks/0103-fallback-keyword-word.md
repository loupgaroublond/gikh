+++
id = "0103"
title = "Fallback: symbols whose Yiddish name would be another keyword's word stay unwrapped"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:21:54Z
updated = 2026-11-29T20:21:54Z
evidence = []
closed_reason = ""
+++

The generator never writes a wrapper name (base name or label) that is the word, or a variant, of a
keyword whose English spelling is not that name: Mode B would read the name as that keyword. Such a
symbol is unwrapped with reason `keyword-word` (fallback class `untranslated`, task 0096 in
`bibliotek/config.yaml`), and stays English until the lexicon gives it another word or the
selection another sense (docs/bibliotek-generator.md §18 item 10). No symbol of today's selection is
affected. Created by the W07 implementation (task 0064).

## Acceptance criteria

- `bibliotek/manifest.yaml` has no `reason: keyword-word` item for the example selection.
- Any future case is resolved by a lexicon or `senses` change recorded in DECISIONS.md, never by
  writing the keyword's word as a name.
