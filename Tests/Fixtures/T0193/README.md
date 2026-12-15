# Held suites of tasks 0193, 0194 and 0197

`held/` holds five files to be activated by copying them to `Tests/GikhCoreTests/` without `.txt`
(the convention of `Tests/Fixtures/T0183/held/`): kept out of the build so the tree stays at its
21 red-by-design tests until the fixes are under way.

| File | Task | What it holds |
|---|---|---|
| `T0193Support.swift.txt` | all | `T0193Program`, `T0193` (convert, compile, run, compare) |
| `T0193_1_ExtensionMembersUnderIf.swift.txt` | 0193 | an own extension member under `#if` (key-path rule R1) |
| `T0194_1_TupleLabelsAcrossFiles.swift.txt` | 0194 | a tuple label declared in another file (key-path rule R2) |
| `T0197_1_KeywordLabelsInCompoundNames.swift.txt` | 0197 | keyword-table words as labels of compound names, through the commands |
| `T0197_2_KeywordLabelRules.swift.txt` | 0197 | the same at the level of `BToC.transpile` |

They need no skeleton: only declarations that exist at `fadbe12d`, and the helpers of the locked
suites (`W08R`, `W09`, `T0145`) and `Tests/Fixtures/T0156/support/Probe.swift`.

The programs are English text inside the test sources; Mode B is made by `gikh to-yiddish` when a
test runs, so no Yiddish word of the lexicon is written in these files (a test that needs the
Yiddish of a name reads it from Mode C). The only Hebrew letters are single-letter names in
`T0197_2` and the library's name in the linker flag.

Report: `evidence/W09/0193-tests-report.md`; red run: `evidence/W09/0193-red-run.log`.
