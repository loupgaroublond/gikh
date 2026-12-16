+++
id = "0150"
title = "The viewer's originals have comments with Latin words: 51 tokens in 10 files fail W09e.5"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T05:40:00Z
updated = 2026-12-02T05:40:00Z
evidence = ["evidence/W09/evidence-lane-report.md"]
closed_reason = "W09e.5 passes; the viewer reconverted; the English evidence redone (D-0166)"
+++

## Acceptance criteria

Check W09e.5 on the converted `Examples/viewer`: 51 Latin-letter tokens in comments of 10 files
(first: `Harness/main.gikh:1`, an English header comment; others name identifiers or tools such
as `swiftc` inside Yiddish comments). Comments are carried over from the originals unchanged, so
the originals have to change (as under D-0102).

- Every comment of `.mode-a/viewer` is Yiddish without Latin letters (a name of the program is
  written as it is in Mode B, or the sentence is reworded); comment text is not lexicon, so this
  needs no canonical word.
- The viewer is converted again; W09e.5 passes; the English evidence of the viewer is redone
  afterwards (it is stale after D-0102 anyway).
