# Task 0108 phase 1

Workspace `.worktrees/t0105`. No jj/git write, no GUI, no helper agent. Nothing else changed under `Tests/`,
`scripts/`, `Spikes/`.

## Declaration added

`Sources/GikhCore/BibliotekManifest.swift`, struct `WrapperModule`:
- line 17: `public var languageMode: Int` (doc comment lines 15–16: the mode of the wrapped interface, D-0061; phase 1 stores it only)
- line 19: `public init(english: String, yiddish: String, compiled: String, reexports: [String], languageMode: Int = 6)`
- line 24: `self.languageMode = languageMode`

Nothing else: the manifest writer and loader, the reader, the generator and `Package.swift` are unchanged; no
behaviour change. The held file compiles with the stored property alone (no loader/writer change needed).

## Build

`NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete! (8.50 sec)`, no warning;
with the held file copied in: `Build complete! (5.29 sec)`, no warning (it compiled unchanged).

## swift test with `Tests/GikhCoreTests/W07_9_LanguageModeAPI.swift` in place

`✘ Test run with 559 tests in 71 suites failed after 2.950 seconds with 35 issues.` Failing: only the three new
`W07_9_` suites (`W07_9_LanguageMode` 4 issues, `W07_9_LanguageModeAPI` 9, `W07_9_Mirror` 22), test functions:
- `W07_9_LanguageMode.theManifestRecordsTheModulesLanguageMode(_:)`
- `W07_9_LanguageMode.theWrapperModuleCarriesItsLanguageMode(_:_:)`
- `W07_9_LanguageModeAPI.theDefaultIsSixAndAModeOtherThanSixIsWritten()` (e.g. `manifest.text.contains("reexports: [], languageMode: 5}")`)
- `W07_9_Mirror.theRunWritesExactlyTheExpectedWrappers()`
- `W07_9_Mirror.disfavoredOriginalsAreWrappedUnlessReachableWithoutALabel()`
- `W07_9_Mirror.theAttributeMirrorsTheOriginalAndReachability(_:)`

Every other test passed (no failure outside `W07_9_`).

## After removing the copy

`Tests/GikhCoreTests/W07_9_LanguageModeAPI.swift` deleted. `shasum -a 256 -c evidence/W07/0108-tests-before-lock.sha256`:
every line `OK` (0 not OK).

VERDICT: PHASE 1 DONE
