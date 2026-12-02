+++
id = "0156"
title = "Key-path literals in Mode C name the wrapper property, not the original"
status = "review"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0156"
depends_on = []
created = 2026-12-02T07:05:00Z
updated = 2026-12-02T17:10:00Z
evidence = ["evidence/W09/0147-0153-diagnosis-report.md", "evidence/W09/0156-impl-report.md", "evidence/W09/0156-merged-checks.log"]
closed_reason = ""
+++

## Acceptance criteria

Diagnosis report §4 and §8 item T1 (class KEYPATH, 8 lines in three apps): a key-path literal on a library type keeps the Yiddish component in Mode C, so the key path is of the wrapper's computed property; identity, `Hashable` and the stored-property fast paths of the original are not guaranteed.

- Tests first (transpiler): goldens as the report's section 4 describes; the three apps round-trip byte-exact; no key-path component of a library type with a Yiddish name is left in the apps' Mode C SIL.
- The fallback is reported like every other English fallback (class and task in the fallback report).

## Notes

2026-12-02T07:55:00Z: hazard shown, rule decided (D-0127, tentative on the dictionary-5 section), tests locked: 18 tests, 10 red at the head; check W09.13. The implementation waits until the lanes now changing the transpiler and the generator are merged.
