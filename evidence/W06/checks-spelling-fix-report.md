# W06 check scripts: fix for official spellings (D-0047)

## Result

All six scripts print their pass lines against `/Users/yankee/Documents/Projects/gikh/.worktrees/w06-impl`, run as `GIKH_ROOT=<w06-impl> NO_COLOR=1 bash scripts/checks/W06.N.sh`:

- W06.1: `A→B goldens (W06_1_) and the smaller parts (W06_0_) pass`
- W06.2: `A→B→A byte-exact for names syntax senses missing (gikh to-yiddish, gikh verify, gikh to-english, cmp)`
- W06.3: `W06.3 passed: the index resolves load(from:) and load(of:) at every use`
- W06.4: `W06.4 passed: output produced and every ambiguous spot warned with file:line and both candidates`
- W06.5: `W06.5 passed: the three missing words stay English and are reported`
- W06.6: `compiled lexicon is current (4677 lines)`

## What changed, per file

Only `scripts/checks/W06.3.sh`, `W06.4.sh` and `W06.5.sh` changed. No fixture changed. `Tests/Fixtures/W06/store/prelude.swift` in w06-impl is byte-identical to before (git status clean).

### Why `prelude.swift` stays unchanged (differs from the brief)

I first respelled `typealias ״גאנץ` as `״גאַנץ` in the w06-impl fixture, as the brief suggested. The Swift suite `W06_3_Index` then failed: it builds that same prelude with `main.gikh.expected` and the test keyword table, whose text uses the unpointed `גאנץ`, so it reports `cannot find type '״גאנץ'` (log `tmp/fix/W06.3.log` at that point). I reverted the fixture. Git shows no diff in w06-impl for that file, and the working tree is unchanged, so the 360 tests are unaffected. After the revert I re-ran `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` in w06-impl: `Test run with 360 tests in 39 suites passed`, and the prelude hash is `de068abf...` again.

The scripts now write the package's own prelude copy instead:
- **Where:** `make_package` in W06.3.sh and W06.4.sh.
- **How:** a Python step replaces exactly one `typealias ״גאנץ = Int` with the official `״גאַנץ` (U+05D2 U+05D0 U+05B7 U+05E0 U+05E5), written as explicit code points.
- **Guard:** it fails with a clear reason if the fixture no longer holds exactly that one line.

### W06.3.sh and W06.4.sh

- **Signature:** the expected signature is built from literal code points. It is `לאָדן(פֿון:)` = U+05DC U+05D0 U+05B8 U+05D3 U+05DF `(` U+05E4 U+05BF U+05D5 U+05DF `:)`. The shared word inside it is `פֿון` = U+05E4 U+05BF U+05D5 U+05DF. Both are official spellings.
- **Removed:** the old derivation from the fixture's `yiddish:` line.
- **Added a guard, `spelling_guard pun laden gants`.** A short Python step reads `Sources/GikhCore/Generated/CompiledSpellingTable.swift` itself (not through `gikh`). It requires the table to map each unpointed word to the literal official one. Otherwise the script fails with "the compiled spelling table does not map ... the check's expected word is out of date".
- **Warning check:** `check_warnings` is otherwise unchanged. The pattern is exact: the official word and signature, no alternative spelling accepted.
- **Dictionary file:** the project dictionary comparison with `לעקסיקאן.yaml.expected` is unchanged, and it passes.

### W06.5.sh

- **Expected words:** the words checked on stdout are now `frobnicate־צאָל` (צ א ָ ל = U+05E6 U+05D0 U+05B8 U+05DC) and `http־קעפּל` (U+05E7 U+05E2 U+05E4 U+05BC U+05DC), written as code points.
- **Guard:** `spelling_guard tsol kepl` checks them against the table file, the same way.
- **Everything else:** the five warnings, no keyword line and the summary line check are unchanged.

## Verification of the spellings against the table

I parsed `CompiledSpellingTable.swift` with my own code (not `gikh`):

| Unpointed | Official |
|---|---|
| גאנץ | גאַנץ |
| פון | פֿון |
| לאדן | לאָדן |
| צאל | צאָל |
| קעפל | קעפּל |

`מאפע` has no row in the table, so it stays unpointed. The brief's `״מאַפּע` is not what the tool writes: the real `main.gikh` has `מאפע` and the build passes with the prelude's `מאפע` unchanged.

## Mutations (each makes a changed script fail)

Log: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/fix/mut.log`.

- **W06.5, `צאל` unpointed** (copy of the script with the code points of `צאל`, run against w06-impl): exit 1, "standard output does not contain 'frobnicate־צאל'".
- **W06.5, `קעפל` unpointed:** exit 1, "standard output does not contain 'http־קעפל'".
- **W06.3 and W06.4 warning check** (`check_warnings`, extracted from the script and run on crafted stderr; the function text is identical in both scripts):
  - official warnings at 19, 20, 21, 21: exit 0
  - the unpointed word and signature: exit 1, "a warning line is not of the form ..."
  - one warning missing: exit 1, "expected exactly 4 warning lines, got 3"
  - candidate `Store.Crate.load(of:)` missing: exit 1, "a warning line is not of the form ..."

  The remaining W06.3 and W06.4 forbidden cases (wrong line, no index warning and the others) were already shown on the mock tree in the first delivery.

I did not run full 10 to 15 minute package builds for the mutations, because the real builds are only needed for the pass lines above.

## Other findings

- No `.build` or `.swiftpm` is left under `Tests/`, `scripts/` or `Spikes/` in either workspace.
- All six scripts are clean in a scalar dump: no format characters, no `\u` plus four hex digits.
- The guard keeps these scripts out of the "derive expectation from the thing it checks" trap. A table change that moves an official spelling will fail W06.3, W06.4 and W06.5 with a clear message instead of a confusing mismatch.

## SHA-256

```
155e358f4196a07ccd3d2c5160c24a36fb165b0dfb75580f29de0627294ab527  scripts/checks/W06.1.sh
fba2dc3a74ee6b102b8eb1c0a9777f4b9ae5b296b9365cfd4dae465f6fa4ea96  scripts/checks/W06.2.sh
e59235a84c748eac168b55e966ceb0280c96c4f0a990bdfc80e02e713457ac6b  scripts/checks/W06.3.sh
a66633665dd262069edd89cbee70fee0a843615061baff14b12b45cd70017654  scripts/checks/W06.4.sh
cbf37c498b9fc39bd110781e299f09d8d057eb99ad92237a026c94df0d92e0ca  scripts/checks/W06.5.sh
d296aac60b467226bd32cb942c1b64e67c20579ecce8ad221ce1c6d318aa9227  scripts/checks/W06.6.sh
de068abfaff81244a1b4b8c4cd1de9308bafa32486959b2cad3a432137a28c4b  Tests/Fixtures/W06/store/prelude.swift (w06-impl; unchanged)
```

VERDICT: DONE
