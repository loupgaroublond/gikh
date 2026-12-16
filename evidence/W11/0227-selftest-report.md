# Task 0227: the tests lane's self-test cases for `sil_parity.py`

Lock change as reviewed (`evidence/W11/0227-review.md` §1c, F2). Not relocked: `testlock.py` was not run and `Tests/tests.lock` is untouched.

## What was done
1. `lock-change.patch` applied (`scripts/examples/sil_parity.py`, `scripts/w11/t0227-expansion.sh`).
2. The F2 print line added after the alignment summary in `sil_parity.py`: `macro names: <Yiddish>→<English> ...`.
3. Fixtures `scripts/examples/fixtures/parity-rules/macro/{lib,libw,a,c,c-line,c-wrong}`; four cases added to `known_differences_selftest.py` (W09.14), in the existing `expect` / `sil` style. The two library modules are compiled to `-emit-module` in the self-test's own scratch directory.

| Case | Expected | Result |
|---|---|---|
| 1 `a` vs `c`: aligned `@Model` / `@״מאָדעל` | exit 0, "Mode C witnesses every requirement as Mode A does" | as expected |
| 2 the recorded pairs | line `macro names: ״מאָדעל→Model` ends the line, so no tuple-label pair is in it | as expected |
| 3 `a` vs `c-line`: macro moved to line 1 | exit 1, `macro @Model expansion` and `macro @״מאָדעל expansion` in the output | as expected |
| 4 `a` vs `c-wrong`: Observation's macro under the same name | exit 1, "exists only in Mode A" | as expected |

## Runs
- W09.14 (`scripts/check.sh --only W09.14`): PASS. The LOCK / LOCK-PINNED / LOCK-AFTER lines fail (20 problems, locked files edited): expected.
- W09d.12 (swiftdata, headless, a few seconds to build the sil): PASS.

## Mutants (throwaway edit of `sil_parity.py`, restored byte for byte afterwards)
| Mutant | W09.14 self-test | Cases that fail |
|---|---|---|
| M1 map every name (constant in the buffer name) | FAIL | case 3 (exit 0 instead of 1) |
| M3 drop the `@`/`#` anchor | FAIL | case 2 (pair line has the tuple-label pair) and case 3 |
| no mapping at all | FAIL | case 1 (exit 1 instead of 0) and case 2 |

Case 4 is not needed to kill these three; it pins that a different macro of the same name still fails.

## Differences from the review
None in behaviour. Detail: case 2 checks the whole pair line ends after `״מאָדעל→Model` (a stray pair would sort before or after it and break the match). The `c-line` fixture puts `@״מאָדעל` at the end of line 1 after `import SwiftData; import L;`.
