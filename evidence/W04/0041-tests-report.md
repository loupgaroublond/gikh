# Task 0041 locked tests report

Files added (only this one; no fixtures, no changes to Sources/, scripts/ or existing tests):
- Tests/GikhCoreTests/W04_0_DollarInIdentifierTests.swift (suite `W04_0_DollarInIdentifier`, inline inputs, W03 helpers, `\u{05BE}` for maqaf)

Build: `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors` is clean.
`swift test --list-tests | grep -c 'W04_0_'` = 12 (parameterized tests count once per function).

Expectations were checked with `swiftc -parse`: `a$b`, `self$b`, `a$`, `a-b$c` style names, `$0`, `$1`, `$p` are each one token and valid; `let $x` is only a semantic error, so `$name` is tested as a use only.

## Fail now (bug-describing), 8 of 12
- aDeclaredNameIsReportedWholeWithItsPosition (9 cases): name reported as the part before `$`
- theNameIsOneWordTokenAndNoStrayDollarToken (9 cases): name is split into several tokens; a `$` becomes a punctuation token
- aKeywordWordInsideANameIsLeftAlone (6 cases): `זיך$ב` is converted to `self$ב`, name split
- aKeywordWordInsideANameIsLeftAloneInAUse
- aUseOfTheNameIsReportedWholeToo
- dollarInsideAStringInterpolationNameIsOneName
- aLeadingDollarWordWithAnotherDollarInsideIsOneName (`$א$ב`, `$זיך$ב`, `$צאל$`)

## Pass now (must keep working), 4 of 12
- theConvertedTextKeepsTheNameAndParses (9 cases; output text and no diagnostics, unchanged by the bug for non-keyword names)
- aKeywordFollowedByOtherThingsIsStillConverted
- closureParametersAreOneNameEach (`$0`, `$1`)
- aLeadingDollarWordIsOneNameAndIsNotKeywordConverted (`$צאל`, `$זיך`, `$צאל1`)
- dollarInStringTextAndCommentsIsUntouched

(That is 5 names; total 12 functions = 7 failing + 5 passing. The failing list above has 7 entries.)

## Undecided
- A leading-`$` word with a further `$` (`$א$ב`) is expected to be one name; this follows Swift but the task text only names the non-leading case. It is isolated in its own test so the fixer can see it separately.
- Interpolation test uses `/(…)` (Mode B syntax), as the W03 fixtures do.

VERDICT: TESTS WRITTEN
