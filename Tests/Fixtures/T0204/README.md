# Held suites of tasks 0204 and 0205

`held/` holds four files to be activated by copying them to `Tests/GikhCoreTests/` without `.txt`
(the convention of `Tests/Fixtures/T0193/held/`). They are kept out of the build so the tree stays
at its 21 red-by-design tests.

| File | Task | Today | What it holds |
|---|---|---|---|
| `T0204Support.swift.txt` | both | | `T0204`: B→A round trip, the report condition for English labels, the facts file of a program |
| `T0204_1_LabelsOfUnwrappedMembers.swift.txt` | 0204 | **red** (4 tests fail, 4 controls pass) | calls and compound names of library members without a wrapper |
| `T0204_2_MemberwiseCompoundNames.swift.txt` | 0204 | **red** (2 tests fail, 3 controls pass) | `Item.init(id:name:)` on a memberwise type with a renamed property |
| `T0205_1_SurvivingMutants.swift.txt` | 0205 | **green** (14 tests pass) | what the review's surviving mutants of the 0193/0194 fixes showed untested |

## How to activate

- **Task 0205 (green, can be activated and locked at once):** copy `T0204Support.swift.txt` and
  `T0205_1_SurvivingMutants.swift.txt`. 14 tests, all pass on `a387fab4`.
- **Task 0204 (red until the defect is repaired):** copy `T0204Support.swift.txt` (once) and the
  two `T0204_*` files. 13 tests: 6 fail today, 7 controls (`control_…`) pass today.

The support file is needed by both; `T0205_1` does not need the `T0204_*` suites and they do not
need it. All of them need the active `T0193Support.swift` and `T0193_1_ExtensionMembersUnderIf.swift`
(for `expectKept`), the helpers of the locked suites (`W08R`, `T0145`) and
`Tests/Fixtures/T0156/support/Probe.swift`. No skeleton is needed: only declarations that exist
at `a387fab4`.

The programs are English text inside the test sources; Mode B is made by `gikh to-yiddish` when a
test runs, so no Yiddish word is written in these files. A test that needs the Yiddish of a name
reads it from Mode C or from the facts file.

Reports: `evidence/W09/0204-tests-report.md`; red run: `evidence/W09/0204-red-run.log`; mutation
run of task 0205: `evidence/W09/0205-mutation-run.md`.

## Corrected after the review of the fix (task 0211)

`T0204_1` `withoutTargetFactsToo` is replaced by `withoutTargetFactsTheRuleDoesNotApply`: the
orchestrator ruled on review finding F1 (tentative D-0161) that under `--no-target-facts` the
label rule of docs/b-to-c.md §4.18 does not apply at all. The old test required the labels to be
restored under the opt-out; the new one requires that none is restored or reported, that B→C→B
and B→A are exact, and that Mode C prints what English prints or is refused by the compiler.
On the code of the fix (`mswssuok`), which restores under the opt-out, the new test **fails**
(the other seven of `T0204_1` pass there); it passes once the ruling is implemented. The copy
that was activated in `Tests/GikhCoreTests/` before this correction still has the old test.
