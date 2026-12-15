+++
id = "0186"
title = "The ligatures װ ײ ױ become the official spelling everywhere (D-0141)"
status = "open"
waypoint = "W09"
kind = "feature"
priority = 2
owner = ""
depends_on = []
created = 2026-12-06T21:30:00Z
updated = 2026-12-14T00:00:00Z
evidence = []
closed_reason = ""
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
