+++
id = "0186"
title = "The ligatures װ ײ ױ become the official spelling everywhere (D-0141)"
status = "done"
waypoint = "W09"
kind = "feature"
priority = 2
owner = ""
depends_on = []
created = 2026-12-06T21:30:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0186-spelling-report.md", "evidence/W09/0186-review.md", "evidence/W09/0154-review-2.md"]
closed_reason = "D-0141, D-0145, D-0152, D-0153: ligatures are the official spelling; reviewed APPROVE WITH CHANGES, changes made; residual findings are task 0198"
+++

## Acceptance criteria

The user's ruling on question A1 (D-0141): digraphs are written as one character.

- A proposed respelling of every lexicon word that holds וו, יי or וי, with the words whose split is not obvious (three or more of ו and י in a row; a consonant yud before a vowel yud) listed apart for the user. At the ruling: canonical 6 words, suggested 145/259/172 and candidates 161/56/169 words with וו/יי/וי.
- `lexicon/canonical.yaml` is changed by the user or on their explicit word for the exact six respellings (וואַרטן, וואַרפֿט, וואַרפֿן, וועקסל, פּריוואַט, אויב); its pinned SHA-256 changes with it, everywhere it is recorded.
- The two-letter spelling is a variant of each word; `gikh fmt` rewrites it to the ligature and `gikh verify` reports it. Tests first.
- The compiled tables and the library are regenerated, every `.gikh` file is regenerated or passed through `fmt`, and the locked fixtures and goldens that change go through reviewed lock changes.
- Every check that passed before passes after.

## Notes

Not started; the build is paused. This reaches every Yiddish file in the repository, so it is done in one piece, when no other lane has converted apps or goldens in flight.

2026-12-10: the same pass changes the canonical word of `guard` from היטער to היתר, on the user's instruction (D-0145). That one edit has the user's word; the six respellings still wait for it.

2026-12-14: the user confirmed that the ruling itself permits the six respellings ("can you think of any reason why that permission isn't already implied?"). All seven canonical edits (the six and `guard`, D-0145) are made in this task without asking again.

2026-12-14: the same pass sets the word of `condition` to צושטאַנד (the user, D-0148 item 9), moves the 18 compound-keyword words of C3 to the canonical tier (D-0148 item 2), and makes the cli's command and flag names English again (D-0148 item 8).

2026-12-15: part 1 of the spelling pass delivered, reviewed (APPROVE WITH CHANGES, changes made) and merged; lock change D-0153. Reports: `evidence/W09/0186-spelling-report.md`, `evidence/W09/0186-review.md`, `evidence/W09/0186-three-in-a-row.md`.

2026-12-15: W09a.9 went from pass to fail with part 1: `Examples/cli/expected-transcript.txt` still holds the flag names in two-letter spelling (five lines). Not patched: the cli's names become English (D-0148 item 8) and the transcript is regenerated with that change.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: the respelling proposal and the apart-list (`evidence/W09/0186-spelling-report.md`, `evidence/W09/0186-three-in-a-row.md`: 243 pairs); the canonical edits made on the user's ruling (D-0141, D-0145, D-0148; `lexicon/canonical.yaml` carries the ligature, and `Tests/tests.lock` pins its current SHA-256 38b61482…; the W08 fixtures keep pinned copies of the old lexicon on purpose, D-0153); `gikh fmt` rewrites and `verify` reports the two-letter spelling (`Tests/GikhCoreTests/T0186_KeywordTwoLetterForms.swift`, report "What changed overall"); tables, library and the five apps regenerated; locked fixtures through the reviewed lock change D-0153. Review: `evidence/W09/0186-review.md:336` `VERDICT: APPROVE WITH CHANGES`, the four changes made (D-0153). Checks: the one regression the pass caused, W09a.9, passes again (`evidence/W09/0154-report.md:101`, `0154-review-2.md:36`); the other failures listed in the report predate the pass. The mixed ligature plus digraph residue is task 0198 (open).
