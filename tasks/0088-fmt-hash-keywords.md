+++
id = "0088"
title = "gikh fmt can still turn a name into a # keyword through a spelling variant"
status = "done"
waypoint = "W08"
kind = "bug"
priority = 1
owner = "tests-0085 (sonnet), then an implementer"
depends_on = ["0085"]
created = 2026-11-29T17:20:04Z
updated = 2026-11-29T21:50:58Z
evidence = ["evidence/W05/0088-tests-report.md", "evidence/W05/0088-implementation-report.md", "evidence/W07/check-non-gui-afad4a2.log"]
closed_reason = "Fixed at ad3224f, tests first (D-0049): 18 tests and check W05.10 locked before the fix. Every non-GUI check passes at afad4a2."
+++

Found by impl-0085 (`evidence/W05/0085-implementation-report.md`, choice 5); rule in D-0049
(tentative). Task 0085's rule compares one word with a keyword row's whole Yiddish text. The rows of
the `#` keywords include the `#`, and some are several words joined by a maqaf, so the words after a
`#` are still rewritten: `#פאראן` becomes `#פֿאַראַן`, which is `#available`. Eight rows of the
compiled spelling table can do this today (listed in the report).

## Acceptance criteria

- Tests first, locked before the code: for a `#` followed by a name (maqaf-joined words included),
  when rewriting its variants would give exactly a keyword row's Yiddish text, `fmt` leaves the
  whole name as written and warns, `verify` reports it, with the keyword-variant message naming the
  `#` keyword; when it would not, the variants are rewritten as before.
- A check sweeps every row of the compiled keyword table against the compiled spelling table and
  fails if `gikh fmt` can produce any keyword's text from a file that did not contain it (this may
  be the sweep of task 0086).
- `docs/fmt-and-verify.md` §3.2 no longer lists the case as not covered.
