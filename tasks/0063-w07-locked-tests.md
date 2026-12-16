+++
id = "0063"
title = "W07 locked tests and fixtures, written from the test plan"
status = "done"
waypoint = "W07"
kind = "test"
priority = 1
owner = "tests-w07 (opus)"
depends_on = ["0049"]
created = 2026-11-28T22:29:02Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W07/tests-report.md", "evidence/W07/tests-before-lock.sha256"]
closed_reason = "W07 tests written, committed and locked; independent reviews of W07 agree (review-3)"
+++

Tests and fixtures from `docs/w07-test-plan.md`, written ahead while W04 is implemented. The one test
that applies dictionary 5 through B→C may be deferred to a second batch if it needs API that only
exists after W04.

## Acceptance criteria

- Tests compile against the skeleton; committed alone and locked; the count is recorded.

Written (`evidence/W07/tests-report.md`): 52 test functions in 10 suites, 14 fixtures, byte-identical to
the plan and to the designer's scratch copies; one test deferred (dictionary 5 applied by B→C needs API
that arrives with the W07 implementation; its source is in the report). They wait in jj workspace
`.worktrees/w07-tests` (change `rrvzmullxpky`) and are committed and locked when W07 is next (D-0034);
their hashes are in `evidence/W07/tests-before-lock.sha256`.

Amended for D-0044 (`evidence/W07/tests-amendment-report.md`): 67 test functions (52 before), 20 fixtures,
byte-identical to the amended plan and the designer's scratch files; the new suite `W07_4_Senses`. The test
that B→C applies dictionary 5 is still deferred: `ModeCDictionaries` has no property carrying dictionaries 2
and 5 yet; its complete source is in the report and is added as a second batch when the W07 implementation
adds that property. `evidence/W07/tests-before-lock.sha256` replaced with the 32 current files. One point
put to the designer: the amended plan gives the derived `pile/` entries the `extension` lines (11, 17) while
the generator doc and the Kit test use the member's own line (12, 18); the tests assert 12 and 18.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: tests compile against the skeleton, committed alone and locked, the count recorded. Count: `evidence/W07/tests-report.md` (52 functions, then 67 after the D-0044 amendment). Committed alone: change `okltzwptroxr` "W07 tests and fixtures (67 tests)". Locked: 28 `Tests/GikhCoreTests/W07_*` files in `Tests/tests.lock`. The deferred B to C dictionary 5 test is `W07_6_BToC.swift`. Independent review: `evidence/W07/review-3.md:54` `VERDICT: AGREE WITH FINDINGS` (its findings became tasks 0106, 0107, 0110).
