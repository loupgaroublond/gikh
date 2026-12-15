# Task 0210: the mutants of the second review, against the held suites

Lane t0210-tests, 2026-12-15, workspace `.worktrees/rev-0206`, on `4cdba7ab` with the seven
`T0210` files active. For each mutant: the edit applied to `Sources/`, `swift build --build-tests`,
`swift test --skip-build --filter 'T0210_[23456]'` (26 tests in 5 suites), `jj restore Sources`,
`jj diff --stat Sources` (`0 files changed` after every one, and at the end).

Unmutated, the same run: 26 tests, 4 fail (the red tests of suites 2, 3 and 4), 98 issues, no
`control_` test fails. So a `control_` test that fails under a mutant is that mutant's kill.

`T0210_1` was left out of these runs (it takes almost four minutes). No mutant here can change it:
m16 and m17 change only what `firstWordNotInFinalForm` does with a row of a marked entry, and the
compiled table, which is all the commands of `T0210_1` use, has none; the others are in `fmt`'s
join rule and in `to-yiddish`/`to-english`, which `T0210_1` does not reach with two names in one
file.

The edits are my reconstructions from the review's one-line descriptions, not the reviewer's own.

| Id | The review's description | The edit | Result | Killed by |
|---|---|---|---|---|
| m07 | `joinedNames`: a word that comes out as a keyword's word is counted like a name | `ModeBFormatter.joinedNames`: `if keywordWords.contains(official.name) { continue }` never taken | **killed** (122 issues) | `T0210_5.control_aKeywordTypedTwoWaysIsNoPairOfNames` (20 issues), `T0210_5.control_fmtFormatsAFileWithAKeywordTypedTwoWays` (4) |
| m10 | the rule "both are spellings the build accepts" removed | `joinedNames`: the alternative `accepted.count >= 2 && spelling.acceptedByTheBuild` never true | **killed** (110) | `T0210_5.control_twoSpellingsTheBuildAcceptsAreTwoNamesWhereverTheyAreDeclared`, all 4 arguments (12) |
| m11 | "accepted by the build" ignores the last letter | `joinedNames`: the last-letter clause of `accepted` always passes | **killed** (138) | `T0210_5.control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared` (40) |
| m16 | the build check does not excuse a marked entry | `BuildForm.firstWordNotInFinalForm`: the `continue` for a marked entry's own spelling never taken | **killed** (107) | `T0210_6.control_theBuildCheckTakesAMarkedEntrysWordAsItIsSpelled` (9) |
| m17 | the build check accepts a marked entry's word typed with a final letter | `firstWordNotInFinalForm`: the branch "a marked entry's word typed with a final letter" never taken | **killed** (103) | `T0210_6.control_theBuildCheckRefusesAMarkedEntrysWordTypedWithAFinalLetter` (5) |
| m23 | `fmt -` prints the join, writes standard output, exits 0 | `fmtStandardInput`: the result of `printJoinedNames` is dropped | **killed** (106) | `T0210_5.control_fmtOfStandardInputWritesNothingWhenItWouldJoinTwoNames` (8) |
| m24 | the collisions are not counted among the names that stay English | `toYiddishFromModeA`: `+ result.compoundCollisions.map(\.position.offset)` removed from the count | **killed** (108) | `T0210_2.control_theCollisionsAreCountedAmongTheNamesThatStayEnglish`, all 10 arguments (10) |
| m25 | `to-english` prints the join and writes the file | `toEnglishCommand`: the result of `printJoinedNames` is dropped | **killed** (114) | `T0210_5.control_convertingAModeBFileWritesNothingWhenItWouldJoinTwoNames` (16) |
| m26 | `to-yiddish` of a Mode B file prints the join and writes the file | `toYiddishFromModeA`, the Mode B case: the result of `printJoinedNames` is dropped | **killed** (114) | the same test (16) |
| m27 | `to-yiddish` prints only the first collision line of a file | `toYiddishFromModeA`: `result.compoundCollisions.prefix(1)` | **killed** (111) | `T0210_2.control_toYiddishSaysACollisionOnceForEachPlace`, all 10 arguments (25), `…OfThreeFiles` (2) |

10 mutants, 10 killed, none survived. None of the ten is one the review marks equivalent (m09) or
possibly equivalent (m03); those two and m01, m08, m13, m14, m18 were not in this lane's brief and
are not tried.

Under every mutant the four red tests of suites 2 to 4 fail as they do unmutated, and no other
`control_` test fails.
