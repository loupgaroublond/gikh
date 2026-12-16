# Held suites of task 0213

Tests for the orchestrator's tentative rulings on the review of task 0211
(`evidence/W09/0211-review.md`, R1 and R2). Activate by copying the three files of `held/` to
`Tests/GikhCoreTests/` without `.txt`; they need the active `T0211Support`, `T0211_1_Rulings`,
`T0193Support`, `T0204Support`, `W08R`, `T0145`.

| File | Today (on `prwqvrnz`) |
|---|---|
| `T0213Support.swift.txt` | `T0213`: a target of `.gikh` and `.swift` files, the flows (plugin directory, plugin file list, without facts, `to-hybrid`) |
| `T0213_1_SwiftSourcesOfTheTarget.swift.txt` | **red**: 6 tests (`pluginDirectory_*` x3, `pluginFileList_*`, `toHybrid_*` x2); 2 controls green |
| `T0213_2_FactsFilePath.swift.txt` | **green**: 4 tests and 2 controls |

13 tests: 6 red, 7 green. Measured in `evidence/W09/0213-red-run.log`; the mutants each green test
kills are in `evidence/W09/0213-mutation-run.md`.

`pluginFileList_*` assumes `gikh target-facts` accepts `.swift` files among its inputs (today it
refuses them: "not a .gikh file"). The directory form (`target-facts <dir>`) needs no new interface.
If the implementer settles another way to hand the `.swift` files to `target-facts`, that one test
must be adapted before locking.
