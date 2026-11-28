# Hardening follow-ups: tests written (tasks 0026-0030)

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/hardening. Only new files were added; nothing under Sources/ and no existing file under Tests/ or scripts/ was changed. (I ran `jj st` once by mistake; it only snapshots this workspace's working copy.)

## Files added
- Tests/GikhCoreTests/W02_11_OtherInvisibleCharacters.swift
- Tests/GikhCoreTests/W02_12_LatinInProjectDictionary.swift
- Tests/GikhCoreTests/W02_13_GershayimInLowercaseWord.swift
- Tests/GikhCoreTests/W02_14_ScalarExactLookup.swift
- scripts/checks/W02.10.sh (mode 644 like W02.9.sh)
- No fixture files: every text is built in Swift (invisible characters via `str(...)`, YAML escapes assembled at run time).

## Build and run (NO_COLOR=1, foreground)
- `swift build --build-tests -Xswiftc -warnings-as-errors`: clean, no new error case needed.
- `swift test`: 238 tests in 21 suites; every failure is in the four new suites, all other tests pass.
- `swift test --list-tests | grep -c 'W02_1[1-4]_'` = 33 test functions: W02_11 = 9, W02_12 = 9, W02_13 = 7, W02_14 = 8 (parameterized tests count once each).
- Failing now (expected), with the reason:
  - W02_11: all rejection tests (named scalars, ranges FE00-FE0F and E0000-E0FFF, the sweep over every default-ignorable/bidi-control scalar, 11 of 12 position cases, the 5 project-dictionary cases): nothing is thrown. Passing now: the acceptance tests (letters, marks, Hebrew points, maqaf, gershayim, and a sweep that every other letter/mark/digit is accepted) and the one position case whose first offender is an old-range scalar.
  - W02_12: every rejection test: nothing is thrown. Passing: digits allowed, a Latin-free dictionary loads, the locked project fixtures load.
  - W02_13: every rejection test (canonical and suggested, keyword entry, location of the second entry): nothing is thrown. Passing: acronyms with gershayim (URL, HTTPS, AB), lower-case without gershayim, Yiddish-only entry with gershayim, and the real lexicon still loads.
  - W02_14: every "must not match" assertion (containsWord canonical and suggested, entries(yiddish:), officialSpelling(ofVariant:) for presentation forms and for reordered marks) fails because `String ==` matches. The "stored form matches" and "normalized by the caller matches" assertions pass.

## Per task
- 0026 (W02_11). Same error and convention as W02.2: `formatCharacterInName(name:scalarOffset:scalar:)`, 0-based scalar offset, first offender, no normalizing. Named scalars: U+061C, 00AD, FEFF, 180E, 034F, 115F, 1160, 17B4, 17B5, 3164, FFA0, FE00/01/0E/0F, E0000/1/20/7F, E0100, E01EF, E0FFF; full sweeps of FE00-FE0F and E0000-E0FFF; one sweep over every scalar with `isDefaultIgnorableCodePoint || isBidiControl`. Plus project dictionary: a `yiddish` with 061C, 00AD, FEFF, FE0F or E0001 gives `invalidValue(line 3, "yiddish", .disallowedCharacter(2, scalar))` (the shape the existing project test uses for U+200B; this part is my extension of the decision to the project dictionary, since its names go through the same predicate).
- 0027 (W02_12). Existing case used, no new case needed: `invalidValue(<entry line>, key: "yiddish", problem: .disallowedCharacter(scalarOffset:, scalar:))`, offset counted in scalars over the whole `yiddish` value (base name and labels), first Latin letter reported; line 3 for the first entry, 4 for the second. Covers all-Latin, Latin after/before/inside Yiddish, after gershayim, maqaf, digit, underscore; U+00E9 and U+0142; ASCII A, Z, a, z; labels, second label, initializer `(from:)`. Digits stay allowed (4 cases) and a realistic mixed dictionary loads.
- 0028 (W02_13). No conflict found: the only real entry with ״ is ור״ל for URL, and the locked tests only pair ״ with upper-case english (URL, HTTPS). ASSUMED error: `invalidValue(<entry line>, key: "yiddish", problem: .disallowedCharacter(scalarOffset: <offset of the first ״>, scalar: U+05F4))`. The implementer may not pick a different shape without telling me (or the lead), because the tests compare the full error. Applies to canonical and suggested tiers; candidates and Yiddish-only entries (no english) are not tested either way.
- 0029 (W02_14). Lookup APIs taking Yiddish text in `Lexicon`: `containsWord`, `entries(yiddish:)`, `officialSpelling(ofVariant:)` (all three tested; `entries(english:)` is ASCII-only). `NameMap.yiddish(for:in:)` / `english(for:in:)` exist but use `Signature` equality, whose doc comment states it is `String` equality; I did not test them (task is about lexicon lookups). If the lead wants them changed too, say so. Mark reordering is tested through variants (stored forms can hold only one mark, variants may hold several, e.g. shin + dagesh + sin dot vs shin + sin dot + dagesh); each reorder case first asserts that the pair is canonically equivalent, so the test cannot pass vacuously.
- 0030 (scripts/checks/W02.10.sh). Same shape as W02.9.sh, second line `# name: ...`. Builds, runs `gikh lexicon --check <dir>` (non-zero on load error or tier conflict) and `gikh lexicon --keyword-table <dir>` (non-zero on a non-Swift keyword, a second keyword entry, two keywords with the same Yiddish, or a table word missing from the lexicon; stdout must be non-empty; the 14 expected "issue: no row for keyword" lines on stderr are hidden from failure output). The directory defaults to `lexicon` and can be overridden with `GIKH_LEXICON_DIR` (my addition, so a failure can be shown on a copy). Passes on the current tree (rc 0).
  Failure demonstrations on copies under /Users/yankee/.claude/jobs/7b2fa5e1/tmp/hardening/ (lex-a..lex-d), each rc 1:
  - lex-a (suggested `func` entry, other Yiddish): `--check` reports "same sense, different Yiddish" conflict.
  - lex-c (suggested `if` entry, other Yiddish): same conflict.
  - lex-b (`keyword: true` on english `notakeyword`): `--keyword-table` error "not a Swift keyword".
  - lex-d (suggested `borrowing` given canonical `if`'s Yiddish): `--keyword-table` error "two keywords have the same Yiddish".
  NOT demonstrated: a word missing from canonical and suggested. By construction the keyword table is built from lexicon entries, so I found no file edit that triggers it; that branch of the CLI is only reachable once dictionaries 2/3/5 are fed to it. The script still fails on it if it ever occurs, since it relies on the CLI's exit code. Also not covered: `sharedYiddish` (printed as an "issue:", exit 0 today).

## Conflicts with locked tests
- W02_2_FormatCharacters.swift, `sweepOfAllUnicodeScalars`: asserts that `Orthography.isForbiddenFormatCharacter` is true for exactly U+200B-200F, U+202A-202E, U+2060-206F in all of Unicode. The 0026 rule must therefore be implemented outside that predicate (a second predicate used by `validateName` and the project loader), or that locked test changes through the lock-change process. My W02_11 does not assert `isForbiddenFormatCharacter` for the new scalars, so it is compatible with the first route. `rejectsForbiddenScalar` also asserts the predicate for the old ranges only; unchanged.
- No other locked test asserts the opposite of a decision. Locked W02_0 lookups (officialSpelling with `\u{05B7}` etc.) use stored scalars and stay green under scalar comparison.

## Assumptions to confirm
1. 0028 error shape (above).
2. 0026 also applies to the project dictionary's `yiddish` (tested with the existing `disallowedCharacter` shape).
3. 0027 uses `disallowedCharacter` with an offset over the whole value; "Latin letter" covers non-ASCII Latin letters (U+00E9, U+0142 are tested).
4. 0026 sweep uses Swift's `isDefaultIgnorableCodePoint` and `isBidiControl` properties (Unicode tables of the installed toolchain) as the definition of the set; this includes unassigned default-ignorable scalars such as U+FFF0-FFF8.
5. scripts/test-counts/W02 and Tests/tests.lock are untouched: counts and lock entries for the new files are for the orchestrator.

VERDICT: TESTS WRITTEN
