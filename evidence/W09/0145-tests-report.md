# Task 0145 tests report

Tests for D-0116, written before the implementation: `gikh to-hybrid` without `--target-facts`
computes the facts of the `.gikh` files it was given.

**Who wrote what.** The tests author (agent tests-0145) wrote the fixtures, the two suites and a
prototype of the change (`0145-prototype.diff`, kept only to show the tests can pass) on
2026-12-01, and was cut off by the usage limit at 14:28Z before running them or reporting. The
orchestrator ran them on 2026-12-02 and made one correction, below. No agent lane was used.

## What is pinned

`Tests/GikhCoreTests/T0145_1_ToHybridComputesFacts.swift` (10 tests), fixture
`Tests/Fixtures/T0145/target` (three files, one in a subdirectory):

- a directory converted without the option equals `gikh target-facts` followed by
  `to-hybrid --target-facts`, file for file (Mode C and source maps), and the cross-file names
  (`גוף`, `שליסל־וועג`, `עלעמענט`, `פֿאַררוקונג`) stay Yiddish;
- `--no-target-facts` (no value, before or after the paths) gives the conversion with empty
  facts; together with `--target-facts` it is a usage error (exit 64, nothing written);
- a facts file given is used as it is and nothing is computed;
- several file arguments are one target; the facts are those of the files given only; a single
  file is converted with its own facts, also in the form that prints to standard output;
- the fallback report and the source map are those of the conversion with facts, and C→B of the
  Mode C gives the source back;
- an input that cannot be read as Mode B still fails the run (exit 1, the file named).

`Tests/GikhCoreTests/T0145_2_Meaning.swift` (3 tests), fixture `Tests/Fixtures/T0145/meaning`:
the suspicion of review 25 §2 exists. The English program prints `2 2 own`; its Yiddish source
converted with empty facts compiles without a warning and prints `1 1 n` (the conformer's `גוף`
becomes `body` while the own protocol's requirement stays `גוף`, so the default implementation
wins; the own `subscript(שליסל־וועג:)` call becomes the builtin `[keyPath:]`). The default
conversion of the directory must print what the English prints; the wrong output with
`--no-target-facts` is pinned as a record of why the default matters.

## The correction

`theSourceMapIsThatOfTheConversionWithFacts` asserted that `main.gikhmap` has no `fallback` row
at all. `דרוקן` → `print` is a fallback with or without facts (variadic, six rows in this
fixture), so the test failed with the prototype for a reason outside the task. The assertion now
names the four cross-file names. The test was not locked yet.

## Runs (orchestrator, workspace `t0145-tests`, on `5a676ba`)

- At the head, without the change: 13 tests, 7 fail, 6 pass (36 issues). The six that pass pin
  behaviour that does not change (the English program, a facts file given, the facts of the files
  given only, a single file, the unreadable input) or already holds by accident (the usage error:
  the option is unknown today, also exit 64).
- With `0145-prototype.diff` applied: 13 of 13 pass.

Expected test total after this suite: 992 + 13 = 1005, of which 7 fail until task 0145 is
implemented.

VERDICT: DONE
