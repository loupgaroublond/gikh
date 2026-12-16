# Task 0211: mutation run against held `T0211_2_StandBackConditions`

Ids R2..R25 are those of the table in `evidence/W09/0204-review.md` ("Mutation"); S1 and S2 are mine. Each mutant
was applied to `Sources/`, `swift test --filter T0211_2` run in the foreground (timeout 900 s; no run timed out),
and the sources restored with `jj restore Sources`; `jj diff --stat Sources` is empty at the end. Baseline: 8 tests
pass in 106 s.

| # | Mutation | Result | Killed by |
|---|---|---|---|
| R2 | no stand-back for a type of the file after a dot | killed | `a-type-of-the-file-after-a-dot` |
| R3 | file's own functions and payload cases not read | killed | `a-payload-case-of-the-file` |
| R5 | compound name stands back for any own function of the name | killed | `a-compound-name-beside-an-own-member-of-the-name` |
| R7 | no stand-back for `own-case` | killed | `an-own-case-of-another-file` |
| R8 | `own-case` stands back even where a function explains it | killed | `an-own-static-function-beside-the-librarys-member` |
| R10 | rows have class `variadic` | killed | `aRestoredLabelHasOneRowOfClassUntranslatedAtTheLabel` |
| R13 | trailing closure not counted | killed | `aTrailingClosureIsAnArgumentOfTheCall` |
| R14 | `canCall` skips no parameter | killed | `parameters-left-out` |
| R16 | no `self.init(…)` in §4.9 item 3 | killed | `theInitFormsOfAMemberwiseType` |
| R19 | reading with issues taken as certain | killed (see below) | `aLabelWithoutACertainReadingStaysAsWritten` (3 expectations) |
| R20 | labels of further trailing closures not read | killed | `theLabelsOfFurtherTrailingClosuresAreRestored` |
| R21 | several unlabelled arguments for one parameter not allowed | killed | `an-unlabelled-variadic-before-a-label` (swiftc: extra argument 'by') |
| R25 | payload cases of the file not read | killed | `a-payload-case-of-the-file` (swiftc: extra argument 'for') |
| S1 | `Self` not resolved in `typePath` (ModeCRequirements) | killed | `theInitFormsOfAMemberwiseType` (swiftc: incorrect argument label, Model.gikh:4) |
| S2 | `T<…>` not resolved in `typePath` | killed | `theInitFormsOfAMemberwiseType` (swiftc: incorrect argument label, main.gikh:5) |

R19: the predecessor's note says it survived. It was run before the test `aLabelWithoutACertainReadingStaysAsWritten`
was committed ("a label of two words without a certain reading", later commit); rerun now, it is killed: with the
mutant the label of line 2 gets a row and a half-English label (3 failed expectations). Not equivalent.

R18 (a label with several readings takes the first) has no effect on today's dictionaries (253 labels, none with two
readings, measured by the predecessor): unkillable until a dictionary has one; recorded, not tested.
Not rerun here (no new run needed, earlier results by the predecessor): R2, R3, R5, R7, R8, R10, R13, R14, R16, R20 killed.
