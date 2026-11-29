+++
id = "0087"
title = "W06 implementation: A-to-B, B-to-A, the project dictionary writer, the compiled lexicon, one index reader"
status = "review"
waypoint = "W06"
kind = "feature"
priority = 0
owner = "impl-w06 (opus)"
depends_on = ["0080", "0071"]
created = 2026-11-29T06:23:55Z
updated = 2026-11-29T17:47:55Z
evidence = []
closed_reason = ""
+++

Implement `docs/a-to-b.md` against the 27 held tests, in jj workspace `.worktrees/w06-impl`, stacked on the
held W06 tests. Includes task 0079 (one shared `CIndexStore` target and low-level reader) and the tests that
close tasks 0042 and 0052. Its real proof: `gikh to-yiddish` then `gikh to-english` over the 42 files of
the five prepared example apps must give every file back byte for byte.

## Acceptance criteria

- Every W06 test passes with the 333 earlier ones; W06.1–W06.6 pass; every earlier non-GUI check still
  passes; the five-app round trip is byte-exact and its remaining Latin names are listed.

Merged at 2935b58: 396 tests pass; the five-app round trip is byte-exact (evidence/W06/implementation-report.md). Non-GUI check run and independent review in progress.
