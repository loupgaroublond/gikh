# Held suites of task 0211

What the independent review of the fix of task 0204 found (`evidence/W09/0204-review.md`) and the
orchestrator's rulings on it (tentative, D-0161). `held/` holds three files, activated by copying
them to `Tests/GikhCoreTests/` without `.txt`. They are kept out of the build so the tree stays at
its 21 red-by-design tests.

| File | Today (on `mswssuok`) | What it holds |
|---|---|---|
| `T0211Support.swift.txt` | | `T0211`: report rows with their column, a project of two modules (`ZzLib` and a program), "the same or refused" |
| `T0211_1_Rulings.swift.txt` | **red**: 6 tests fail, 3 controls pass | rulings 1 to 3: another module, the opt-out, a labelled variadic |
| `T0211_2_StandBackConditions.swift.txt` | **green**: 6 tests pass | the row of a restored label, each stand-back condition, the `init` forms |

17 tests in all: 6 fail today (all in `T0211_1`), 11 pass (3 controls of `T0211_1`, the 8 of `T0211_2`).

Both suites need `T0211Support`, the active `T0204Support.swift` and `T0193Support.swift`, the
helpers of the locked suites (`W08R`, `T0145`) and `Tests/Fixtures/T0156/support/Probe.swift`. No
skeleton is needed.

`T0211_2` can be activated and locked at once. `T0211_1` is red until the rulings are implemented;
its three `control_…` tests pass today and must keep passing.

The programs are English text inside the test sources; Mode B is made by `gikh to-yiddish` when a
test runs. No Yiddish word is written in these files: the wrapper library is found beside `gikh`
as the one static library whose name is not ASCII, and the one test that needs a Yiddish label
that no dictionary reads makes it from the Mode B text. Yiddish is compared by scalars.

## The two-module project

`T0211.outcomes(_: Project)` converts the module `ZzLib` and the program each as a target of its
own (A→B, B→C with the facts of its own files), builds the module with
`swiftc -parse-as-library -emit-module -emit-library -static -module-name ZzLib`, and the program
against it; once from the English sources, once from Mode C with the wrapper library.

## What `T0211_1` asks of ruling 1 beyond its first wording (D-0161 item 1 widened: the rule stands back in the whole TARGET)

`two-modules-import-in-another-file`: the `import ZzLib` stands in another file of the target than
the call. An extension member of an imported module is visible in every file of the target (shown
by a run, see `evidence/W09/0211-tests-report.md`), so the English program calls the module's
member there too. The test asks only for the safety property (the same output or a refusal), not
for a way of getting it.

See also `Tests/Fixtures/T0204/README.md`: the held `T0204_1` `withoutTargetFactsToo` was replaced
under ruling 2.
