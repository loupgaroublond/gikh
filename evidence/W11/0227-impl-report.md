# Task 0227: the implementation report

Implementer of task 0227, workspace `.worktrees/t0227`. Decision: D-0178. Proposed lock change:
`evidence/W11/0227-proposed-lock-change/` (not applied).

## What was built

- **Generator** (`InterfaceReading.swift`, `BibliotekMacros.swift`, `BibliotekGenerating.swift`,
  `BibliotekForms.swift`). The reader now reads public, non-SPI, non-underscored macros that have an
  `#externalMacro` definition. ביבליאָטעק declares a macro when all of these hold:
  - its type name (`State`, `Observable`, `Model`, `Query`, `Predicate`) is selected;
  - its `#externalMacro` names the implementation in `BibliotekMacros.implementations`;
  - if it has labels, dictionary 2 has an initializer of that type with the same English labels. The
    macro then takes that initializer's Yiddish labels.

  Each declaration keeps the SDK's attributes, roles, names, conformances, generics, result and
  `where`, with the Yiddish name and labels and the same `#externalMacro`. It goes into the wrapper
  file of the macro's module group, after the wrappers. A macro read twice in one group is declared
  once. The form check accepts these five; any other macro is still a type declaration.
- **Generated, SDK 27.3:** nine declarations, in four files.

  | Module | Declarations |
  |---|---|
  | ״גיך־ו״י | `״צושטאַנד()`, `״צושטאַנד(אָנפֿאַנגיק־װערט initialValue:)` |
  | ״באַאָבאַכטונג | `״באַאָבאַכטבאַר()` |
  | ״גיך־דאַטן | `״מאָדעל()`, `״אָנפֿרעג()`, three labelled `״אָנפֿרעג(פֿילטרירן:סאָרטירן:[סדר:]טראַנזאַקציע:)` |
  | ״יסוד | `״פּרעדיקאַט` |

  The manifest (dictionary 2) is byte for byte unchanged. `CompiledBibliotek.swift` is regenerated.
- **B→C** (`MacroSelectorDictionary.swift`, `MacroSelectorLoader.swift`, `ModeCDictionary5.swift`):
  - The new `library-macros:` section of dictionary 5 (`keepsName`). B→C leaves those five names
    Yiddish and reports no fallback for them.
  - `#״פּרעדיקאַט`'s members stay English under the `macro-argument` fallback of task 0100.
  - The `Query(sort:)` fallback (task 0098) is used only where no Yiddish-labelled initializer takes
    the use's labels.
  - `@main`, `Attribute`, `Relationship`, `Transient` and their arguments are unchanged fallbacks of
    task 0098.
- **Dictionary 5 and the selection:**
  - The five moved from `macros:` to `library-macros:` (at the end of the file; D-0178 §1).
  - `{namespace: SwiftData, english: Model}` was added to `bibliotek/selection.yaml`.
  - Nothing under `lexicon/` was touched: every Yiddish name and label was already canonical.
- **Docs:** `docs/bibliotek-generator.md` §6.2a, §7.5, §11, §12.1c, §12.2, §12.3, and
  `docs/b-to-c.md` §4.11 cover what is generated, what stays English, and the limits.
- **New tests (not locked):** `Tests/GikhCoreTests/T0227_3_ImplementationChoices.swift` has seven
  tests, counted in `scripts/test-counts/T0227-impl` (7). They cover:
  - what `library-macros:` accepts and refuses;
  - the real dictionary 5;
  - the form check, both ways;
  - that generated files pass the form check and add no entry to dictionary 2;
  - that a macro is declared once per group.

## Readings of the tests lane's open points (evidence/W11/0227-tests-report.md)

1. **How a macro is selected:** by the type name of a selected entry without labels. The five are
   recognised by their implementation (`module/type`), not by their name alone.
2. **A labelled overload:** declared only through a wrapped initializer of the same English labels.
   This gives `Query`'s three labelled overloads and `State(initialValue:)`. It does not give
   `State(wrappedValue:)`, because no `init(wrappedValue:)` is selected, nor `Query`'s `animation:`
   and `sectionBy:` overloads.
3. **Copied verbatim:** attributes, generics, parameter types, defaults, result and `where` are
   copied. Only `#externalMacro` is rewritten, from its parsed strings, on one line.
4. **B→C reads the manifest** for the Yiddish labels of initializers, through the compiled bibliotek
   constants. The library macro's base maps to `Module.Type` for that lookup.
5. **A file's own `״צושטאַנד`:** a project declaration of the same name shadows the library's as in
   Swift. Nothing special was added, and T0227_2 covers what is locked.
6. **Mangled names and the screen:** macro expansion buffers now carry the Yiddish name. This is why
   `sil_parity.py` needs the lock change (§ below). The GUI checks are not run here.
7. **verify:** `gikh verify` was not changed, and I did not run it separately. W09x.7 builds every
   app from its `.gikh` files and checks that its Mode C is `gikh to-hybrid`'s.
8. **Compiled constants:** `CompiledBibliotek.swift` carries `keepsName`, `module` and the tasks. It
   is regenerated with the library.

## Acceptance

- **Locked suites `T0227_1_MacroDeclarations` and `T0227_2_MacroNamesInModeC`:** 28 of 28 green.
  With T0227_3, 35 of 35.
- **`GIKH_ROOT=$PWD bash scripts/w11/t0227-expansion.sh`:**
  - As locked: **exit 1**, "no …/.build/out/Products/Debug/Modules: the library module was not
    built". The swiftbuild layout has no `Modules/`, so the library mode can never pass whatever the
    library holds. The tests lane ran only the control mode.
  - Control mode as locked: PASS.
  - With the proposed one-line change (a scratch copy run against the workspace): **exit 0**, all six
    pairs equal.

    | Pair | Normalised lines equal |
    |---|---|
    | state | 67 |
    | observable | 128 |
    | model | 138 |
    | query | 112 |
    | query-sort | 112 |
    | predicate | 157 |

    Log: `evidence/W11/0227/expansion.log`.
- **The denied edit:** the permission system refused my edit of the locked script in the workspace.
  Following the brief, I did not work around that. Every "with the patch" run used copies in scratch,
  so the "apply, run, `jj restore`" step was not done in the workspace.

## Checks (`NO_COLOR=1 GIKH_MODE_A_DIR=… scripts/check.sh --only <ID>`)

"Before" is the state recorded in `PROGRESS.md` at the base, where all of these pass.

| Check | Before | After (as locked) | After + PROGRESS.md table | After + proposed lock change |
|---|---|---|---|---|
| W07.1, W07.9, W07.10, W07.11 | pass | pass | | |
| W08.1, W08.4 | pass | pass | | |
| W09.0, W09.13, W09.14 | pass | pass | | W09.14 self-test pass |
| W09a.7, .10, .11, .12 | pass | pass | | .11/.12 pass |
| W09b.7, .11, .12 | pass | pass | | pass |
| W09b.10 | pass | **fail** (table: macro 15/3, run 1/1) | pass | |
| W09c.7, .11, .12 | pass | pass | | pass |
| W09c.10 | pass | **fail** (13/3 vs 1/1) | pass | |
| W09d.7, .11 | pass | pass | | pass |
| W09d.10 | pass | **fail** (40/11 vs 10/6) | pass | |
| W09d.12 | pass | **fail**: 15 witnesses differ only in the buffer name `@Model` vs `@״מאָדעל` | | **pass** |
| W09e.7, .11, .12 | pass | pass | | pass |
| W09e.10 | pass | **fail** (4/3 vs 1/1) | pass | |

- The W09x.10 failures come from `PROGRESS.md`'s W09-fallbacks table, which is not locked. It is
  updated in an ordinary commit, and `check-10.sh` passes for all five apps after it.
- The W09x.11 known-differences lists are unchanged. The W09x.12 runs with the patch used a copy of
  `scripts/examples/`. Logs: `evidence/W11/0227/parity-with-patch.log`.

## Counts (evidence/W11/after/<app>/fallbacks.tsv, against evidence/W11/baseline)

| App | Before | After | Removed rows |
|---|---|---|---|
| cli | 33 | 33 | none (its `main` stays) |
| swiftui | 44 | 30 | State 13, Observable 1 |
| charts | 36 | 24 | State 11, Observable 1 |
| swiftdata | 76 | 46 | State 12, Predicate 7, Query 5, sort 3, Model 3 |
| viewer | 25 | 22 | State 2, Observable 1 |
| **all** | **214** | **155** | macro rows 73 → 14 |

Every removed row is a `macro` row of one of the five, or of `sort`, and no row was added.

## The proposed lock change

The patch is `evidence/W11/0227-proposed-lock-change/lock-change.patch`; the README beside it gives
old → new and why. It changes two files:

- **`scripts/w11/t0227-expansion.sh`:** reads the module directory as `W07.2.sh` does.
- **`scripts/examples/sil_parity.py`:** names a macro expansion buffer with Mode A's macro name. The
  pairs come from the source alignment at `@`/`#`.

It moves no golden, list or count file. The tests-first tests for the `sil_parity.py` rule are left to
the tests lane; the README lists what they should pin.

## Test runs (each alone, in the foreground, under a process-group wrapper)

| Run | Result | Time |
|---|---|---|
| `--filter T0204_1` | 8 passed | 167 s |
| `--filter T0213_` | 13 passed | 117 s |
| `--filter T0211_` | 17 passed | 88 s |
| `--filter T0210_` | suites 2, 3, 4, 5, 6 passed; **timed out at 580 s** inside T0210_1 | 580 s |
| T0210_1, by test | `theBuildTakesAVariantThatFmtRewrites` 7 s, `control_theBuildTakesAVariantThatFmtLeaves` 2 s, `control_theListsAreWhatTheySay` 1 s, `control_theOfficialSpellingsAreBuilt` 23 s: passed | |
| T0210_1 `theBuildTakesEveryWordAsTyped` (and `control_theBuildTakesEveryOtherWordAsTyped`, which shares its lazily computed findings over 1000+ words) | **not completed: timed out at 580 s** with the machine's load at about 12 (another lane's tests). It does not read dictionary 5 or the library macros. | |
| Whole `swift test` | `--skip 'T0204_1\|T0210_\|T0211_\|T0213_'`: **1304 tests in 183 suites passed** | 216 s |

- **Why the whole run was split.** A whole `swift test` in one call exceeds the 10-minute foreground
  limit, so it was run as the skip run plus the runs above. Every test passed except the two T0210_1
  universe tests, which did not finish.
- **The test-count files:** they sum to 1199 (with `T0227-impl`), while Swift Testing reported 1304
  in the skip run alone. W00.7, not run here, will tell whether the count files are behind.
- **Leftover processes:** the testing helper starts its own process group, so a timed-out run left
  `swiftpm-testing-helper` running twice. I stopped both by pid; both were my own (`--filter T0210_`
  in this workspace).

## What remains for the screen (not mine)

- W09b.9, W09c.9, W09d.9 and W09e.9 on the windowed apps:
  `scripts/check.sh --only W09b.9` (then `W09c.9`, `W09d.9`, `W09e.9`) from a session with the screen
  unlocked.
- The change is not to be merged before they run.

## Limits

- Only the five are declared. `Attribute`, `Relationship`, `Transient` and `@main` stay English, and so
  do the members inside `#״פּרעדיקאַט {…}` (task 0100).
- **Unlabelled overloads:** `@״צושטאַנד(װערט)` with an unlabelled wrapped value works through
  `State()` / `State(initialValue:)` as SwiftUI's does. A labelled use with labels no initializer
  takes stays English (`Query(sort:)` under task 0098).
- **W07.6's parser** forces `library-macros:` to the end of dictionary 5. A future section added after
  it would be read as part of it.
- The two T0210_1 universe tests were not completed (above).

## Disk

- 19 GB free at the end.
- My builds: `.build` 1.3 GB, which I kept for reruns.
- `Examples/*/.build` (the W09x.7 xcodebuild outputs, 735 to 777 MB each, about 3.8 GB) were deleted.
- The scratch directory was deleted.
