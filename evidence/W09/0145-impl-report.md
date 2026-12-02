# Task 0145 implementation report

Implementer: agent impl-0145, workspace `t0145-impl`, on `b744b9e6`. Nothing is committed; the
changes are in the working copy.

## What changed

- `Sources/gikh/TranspileCommands.swift`
  - `TranspileOptions.noTargetFacts`; `parseOptions` reads `--no-target-facts` as the one option
    without a value (before or after the paths).
  - `toHybridCommand` accepts the option; `--target-facts` together with it is a usage error
    (exit 64, before anything is read or written).
  - With neither option, the new `computedTargetFacts` runs the prepass over the `.gikh` inputs
    (sorted by absolute path in Unicode scalar order, as `gikh target-facts` does) with the
    dictionaries and fallback table `to-hybrid` already built, and the result goes into
    `dictionaries.targetFacts`. With `--target-facts` the code path is the old one, untouched.
- `Sources/gikh/main.swift`: the usage text reads `[--target-facts <file> | --no-target-facts]`.
- `docs/b-to-c.md`: the command list of §8 and §8.5 (rewritten opening: the three cases, the
  usage error, what happens when the prepass fails, that the build does not go through this).
- `docs/a-to-b.md` §8.4 and `docs/tooling.md` §6: one sentence each pointing at the new default.
- `DECISIONS.md`: a dated note appended at the end of D-0096's entry, pointing to D-0116 and
  D-0117. Nothing earlier is rewritten.
- `evidence/W09/0145-impl-report.md` (this file), `evidence/W09/0145-impl-tests.log`.

Nothing under `Tests/`, `scripts/`, `Spikes/` or `lexicon/` was touched.

## The prototype

Used as the starting point for the option parsing and the usage error. The facts computation is
my own instead of a call to `scanTargetFacts`, for three reasons: errors name the file as it was
given on the command line (the form every other `to-hybrid` error has) rather than by absolute
path; every file that cannot be scanned gets its line, not only the first; and the fallback files
are not loaded a second time.

## The plugin

`Plugins/GikhPlugin/GikhPlugin.swift` runs `gikh target-facts <inputs> -o <facts> --stamp <stamp>
[--fallbacks …]` once per target (line 115) and `gikh transpile-for-build <input> <output>
[--fallbacks …] --target-facts <facts>` per file (lines 127 to 133). It never runs `to-hybrid`,
and neither `targetFactsCommand` nor the `transpile-for-build` path was changed. The plugin's
invocation is unaffected.

## Tests

- Build: `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`.
- `swift test --filter T0145`: `Test run with 13 tests in 2 suites passed` (7 were red at the head).
- `swift test` (whole suite): exit 0, `Test run with 1005 tests in 142 suites passed`, 0 failed.
  Summary in `evidence/W09/0145-impl-tests.log`.
- `python3 -I scripts/testlock.py verify`: `lock: 1104 locked file(s) verified`.

## The helper run

How each locked helper calls it (read, not changed):

- `scripts/examples/tcpf.sh:30`: `"$GIKH" to-hybrid "$EX/Sources" -o "$TC"`
- `scripts/examples/check-7.sh:96`: `"$GIKH" to-hybrid "$EX/Sources" -o "$WORK/c"`
- `scripts/examples/parity.sh:48`: `"$GIKH" to-hybrid "$EX/Sources" -o "$WORK/c"`
- `scripts/examples/check-10.sh:20`: `"$GIKH" to-hybrid "$EX/Sources" -o "$WORK/c" --fallback-report "$WORK/f.tsv"`

All four give one directory and no facts option, so with this change each converts with the
facts of that directory. The run, with the freshly built `.build/debug/gikh` (S = scratch):

```
gikh to-hybrid Examples/swiftdata/Sources -o S/a                          exit 0
gikh target-facts Examples/swiftdata/Sources -o S/F                       exit 0  (178 lines)
gikh to-hybrid Examples/swiftdata/Sources --target-facts S/F -o S/b       exit 0
diff -r S/a S/b                                                           no difference, 20 files
```

**A finding the orchestrator should know:** for `Examples/swiftdata` as converted today,
`--no-target-facts` also gives the same 20 files (`diff -rq S/a S/c` prints nothing). The facts
are not empty (83 `declared`, 62 `own-member`, 17 `own-case`, 10 `property`, 5 `memberwise`), but
no fallback in this app depends on them. So the swiftdata run shows that the default equals the
two-step form; it does not by itself show that facts are used. That is shown on the locked
fixture: `gikh to-hybrid Tests/Fixtures/T0145/target -o S/ta` equals the two-step form and
differs from `--no-target-facts` in four files (`main.swift`, `main.gikhmap`, `Sub/Extra.swift`,
`Sub/Extra.gikhmap`), and by the 13 tests. It also means this change alters nothing about
swiftdata's Mode C, so checks W09d.7, .10 and .11 cannot have moved because of it. I did not run
them.

Other forms checked by hand: both options together print the usage error, exit 64, and create no
output directory; `gikh to-hybrid <file>` prints the Mode C made with the file's own facts;
a missing path still gives `<path>:1:1: error: no such file or directory`, exit 1.

## Choices the task did not settle

1. **When the prepass fails, nothing is written** (exit 1). Before, a file with an error was
   skipped and the others were still written. Facts of only some files would give a wrong
   conversion silently, which is what D-0116 removes. With `--target-facts` or
   `--no-target-facts` the old per-file behaviour is unchanged.
2. **Prepass errors use the path as given**, `<path>:<line>:<column>: error: …`, one line per
   file that fails, where `gikh target-facts` prints the absolute path and stops at the first.
3. **Mode A and Mode C `.swift` inputs give no facts.** D-0116 says "the `.gikh` files it was
   given", and `gikh target-facts` refuses `.swift`. A Mode A directory given to `to-hybrid` is
   therefore still converted (A→B, then B→C) with empty facts, the same silent gap for that
   input. Closing it means scanning the A→B results; it could change locked W06 output, so I
   left it and suggest a task.
4. **The standard-output form takes no option.** `gikh to-hybrid <file> --no-target-facts`
   without `-o` is the existing "needs -o" usage error. A single file is its own target, so the
   opt-out has little use there. docs/tooling.md §6 says so.
5. **No `.gikh` input means empty facts without a scan**, so a run over only `.swift` files does
   exactly what it did.
6. **The usage error's wording**: `--target-facts and --no-target-facts exclude each other`.
7. I also added one sentence to docs/a-to-b.md §8.4, which the brief did not name, because it
   describes `to-hybrid` on Mode B.

## Locked tests

None seems wrong. One remark: `anInputThatCannotBeReadAsModeBStillFailsTheRun` only asks for
exit 1 and the file's name, so it does not pin choice 1 (whether the other files are written).

## Not done

- Checks W09d.7, .10, .11 were not run (see the finding above).
- `Examples/viewer` has four `.gikh` files but no `Sources` directory at this commit, so there
  was no second app to run.

## Disk

Deleted before the final message: the workspace's `.build` and the scratch run directory
(`impl-0145/run1`). Kept in scratch: `full-test.log` (the whole `swift test` output). Afterwards
`du -sh`: workspace  25M, scratch 452K.

VERDICT: DONE
