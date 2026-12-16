+++
id = "0187"
title = "Full YIVO pointing is the rule: the lexicon read against it, the documents corrected (D-0142)"
status = "done"
waypoint = "W09"
kind = "translation"
priority = 3
owner = ""
depends_on = []
created = 2026-12-06T21:50:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0186-spelling-report.md", "evidence/W09/0186-review.md"]
closed_reason = "D-0142 and D-0153: full YIVO pointing is the rule; docs changed; T0187 pins it; residual vocalic vov/khirik-yud is task 0200"
+++

## Acceptance criteria

The user's ruling on question A2 (D-0142).

- Every suggested and candidate spelling is read against the YIVO standard; a proposed respelling for each word that lacks a point the standard writes (known at the ruling: an unpointed פ in `הטטפור״ל` and `סופאויב`), with the old spelling kept as a variant. Canonical is not touched; its 31 spellings already follow the rule.
- The documents that say "pointing only where needed" say the new rule (`docs/lexicon-format.md` and whatever repeats it). `gikh-design_5.md` spelling rule 1 is changed only on the user's word.
- A check or test pins that no official spelling holds an unpointed non-final פ, and that none uses בּ דּ גּ תֿ כֿ unless it is canonical.
- Done together with task 0186 (the ligatures), in one pass over the lexicon and the Yiddish files.

## Notes

Not started; the build is paused.

2026-12-15: part 1 of the spelling pass delivered, reviewed (APPROVE WITH CHANGES, changes made) and merged; lock change D-0153. Reports: `evidence/W09/0186-spelling-report.md`, `evidence/W09/0186-review.md`, `evidence/W09/0186-three-in-a-row.md`.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: the lexicon read against YIVO and respelled (same pass, `evidence/W09/0186-spelling-report.md`; the 243-word map); the documents state the new rule: `docs/lexicon-format.md:246-249` ("this replaces pointing only where needed"); `gikh-design_5.md` spelling rule 1 was changed on the user's word (D-0142 "reverses spelling rule 1", decided by the user); a test pins no unpointed non-final פ and no forbidden pointed forms: `Tests/GikhCoreTests/T0187_LexiconSpelling.swift`; done with 0186 in one pass. Review `evidence/W09/0186-review.md:336` APPROVE WITH CHANGES; what the review found beyond the criteria (a missing וּ or יִ in about 2,100 spellings) is task 0200 (open).
