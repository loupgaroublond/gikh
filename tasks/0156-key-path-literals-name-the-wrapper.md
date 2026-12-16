+++
id = "0156"
title = "Key-path literals in Mode C name the wrapper property, not the original"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0156"
depends_on = []
created = 2026-12-02T07:05:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0156-impl-report.md", "evidence/W09/0177-review.md", "evidence/W09/0156-merged-checks.log"]
closed_reason = "D-0127 and D-0135: key-path components of library members stay English and are reported; W09.13 passes; review PASS WITH FINDINGS"
+++

## Acceptance criteria

Diagnosis report §4 and §8 item T1 (class KEYPATH, 8 lines in three apps): a key-path literal on a library type keeps the Yiddish component in Mode C, so the key path is of the wrapper's computed property; identity, `Hashable` and the stored-property fast paths of the original are not guaranteed.

- Tests first (transpiler): goldens as the report's section 4 describes; the three apps round-trip byte-exact; no key-path component of a library type with a Yiddish name is left in the apps' Mode C SIL.
- The fallback is reported like every other English fallback (class and task in the fallback report).

## Notes

2026-12-02T07:55:00Z: hazard shown, rule decided (D-0127, tentative on the dictionary-5 section), tests locked: 18 tests, 10 red at the head; check W09.13. The implementation waits until the lanes now changing the transpiler and the generator are merged.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: tests first, the three apps round-trip byte-exact, no wrapper key-path component left in the apps' Mode C; the fallback reported with class and task. `evidence/W09/0156-merged-checks.log:8` `PASS W09.13` (and `evidence/W09/2026-12-15-full-check-run.txt:97`); `evidence/W09/0156-impl-report.md`; the `key-path` class is a column of the PROGRESS.md fallbacks table (line 178). Independent review (task 0177, done): `evidence/W09/0177-review.md:187` `VERDICT: PASS WITH FINDINGS`; residual items are tasks 0195, 0196, 0226, 0176 (all open).
