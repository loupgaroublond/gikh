+++
id = "0087"
title = "W06 implementation: A-to-B, B-to-A, the project dictionary writer, the compiled lexicon, one index reader"
status = "done"
waypoint = "W06"
kind = "feature"
priority = 0
owner = "impl-w06 (opus)"
depends_on = ["0080", "0071"]
created = 2026-11-29T06:23:55Z
updated = 2026-11-29T18:49:39Z
evidence = ["evidence/W06/implementation-report.md", "evidence/W06/review.md", "evidence/W06/review-2.md", "evidence/W06/check-non-gui-6ba4e1f.log"]
closed_reason = "Merged at 2935b58; 425 tests and every non-GUI check pass at 6ba4e1f; independently reviewed twice. The tag waits for the GUI checks (task 0056)."
+++

Implement `docs/a-to-b.md` against the 27 held tests, in jj workspace `.worktrees/w06-impl`, stacked on the
held W06 tests. Includes task 0079 (one shared `CIndexStore` target and low-level reader) and the tests that
close tasks 0042 and 0052. Its real proof: `gikh to-yiddish` then `gikh to-english` over the 42 files of
the five prepared example apps must give every file back byte for byte.

## Acceptance criteria

- Every W06 test passes with the 333 earlier ones; W06.1–W06.6 pass; every earlier non-GUI check still
  passes; the five-app round trip is byte-exact and its remaining Latin names are listed.

Merged at 2935b58: 396 tests pass; the five-app round trip is byte-exact (evidence/W06/implementation-report.md). Non-GUI check run and independent review in progress.
