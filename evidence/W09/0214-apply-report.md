# Task 0214: apply report (the reviewed corrections)

Workspace `.worktrees/t0227`, on top of review change `qultltyo`. Every diff applied exactly (no offset, no fuzz).

## Commits (in order), with `jj diff --name-only`

| Change | Commit | Paths |
|---|---|---|
| zyppqlrv | d09bb332 | `Sources/GikhCore/ModeCModels.swift` (review F1 + F3 diff) |
| uskmxxtq | c232e47a | `Tests/GikhCoreTests/T0214_1_ModelNamesInModeC.swift` (patch 1, second hunk corrected to `!$0.hasSuffix("{")`), `Tests/GikhCoreTests/T0227_2_MacroNamesInModeC.swift`, `Tests/Fixtures/T0227/btoc/all-five.expected` (patch 2 as is) |
| qltsxzms | 965f5590 | `scripts/examples/fallbacks.py` (patch 3 with the corrected FORCED = {"model-name": "0214"} and the name check), `scripts/examples/known_differences.py`, `scripts/examples/known-differences/swiftdata.txt` (patch 4 as is, without the optional guard) |
| vukmypqq | 9023c9eb | `PROGRESS.md` (fallback table gains the model-name column) |

## LOCKED paths replaced (await relock by the orchestrator)

- Tests/GikhCoreTests/T0214_1_ModelNamesInModeC.swift
- Tests/GikhCoreTests/T0227_2_MacroNamesInModeC.swift
- Tests/Fixtures/T0227/btoc/all-five.expected
- scripts/examples/fallbacks.py
- scripts/examples/known_differences.py
- scripts/examples/known-differences/swiftdata.txt

## NEW paths under Tests/ or scripts/ awaiting locking (not in `Tests/tests.lock`)

- Tests/GikhCoreTests/T0214_2_ImplementationChoices.swift
- scripts/test-counts/T0214-impl

## Results

- `swift build`: complete, 0 warnings.
- `swift test --filter 'T0214|T0227|W07_6|W09_6'`: 115 tests in 8 suites, 1 FAILS (see Deviation): `T0214_2_ImplementationChoices.aLetAStaticAPropertyWithoutATypeAndTwoBindingsAreLeftAsTheyAre`. Everything else passes.
- `swift test --filter T0183`: 73 tests, 63 failing tests, nothing else (as before).
- `scripts/w09/t0214-store.sh`: PASS names, PASS fixed, "t0214-store: passes".
- check.sh: W09d.7 PASS, W09d.10 PASS, W09d.11 PASS, W09d.12 PASS, W09.14 PASS. LOCK, LOCK-PINNED, LOCK-AFTER FAIL in each run (10 locked-file problems, first `Tests/Fixtures/T0227/btoc/all-five.expected`), as expected before the relock.
- Mutant, patch 1: Mode C with the first property of each model left without a forwarder (Yiddish name kept): `theSwiftDataExampleHasNoYiddishModelNameLeftInModeC` and `differentYiddishNamesGiveDifferentAsciiNames` both fail (12 T0214_1 tests fail in all). Source restored.
- Mutant, patch 3: first `macro` row relabelled `model-name` with its own task: W09d.10 FAIL ("class model-name: task 0098, not 0214"); same row with task 0214: W09d.10 FAIL (not a model or a forwarded property). `check-10.sh` restored.
- F1: Mode B model `באַשטימען צאָל = 0` (no annotation) → `gikh to-hybrid` → `swiftc -typecheck`: stops with `Models.gikh:4:30: error: a stored property of a SwiftData model needs a type annotation in Gikh (D-0183 point 10)`.

## Deviation

Task 0214's own implementer test `T0214_2_ImplementationChoices.aLetAStaticAPropertyWithoutATypeAndTwoBindingsAreLeftAsTheyAre` (not yet locked) pins the old behaviour for `באַשטימען זײַט־צאָל = 0`: it expects the line `    var זײַט־צאָל = 0\n` to be the whole line and fails at line 155 because F1 appends `; #error(...)`. This is the intended effect of F1, so that test needs a new expectation (the `#error` line) from whoever owns it; I did not edit it (outside the named diffs). Nothing else deviated.
