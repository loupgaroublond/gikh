# W05 implementation report

Implementer: impl-w05. Workspace `.worktrees/w05-impl`. No jj or git command that writes was run.
Nothing under `Tests/` or `scripts/` was changed. `lexicon/` was not touched. No GUI app was
launched; `W01.6.sh`, `W01.8.sh`, `W04.4b.sh` and `scripts/check.sh` were not run.

## 1. What was built, file by file

| File | What |
|---|---|
| `Sources/GikhCore/ModeBErrorMessages.swift` | `ModeBError.message` (§6.3, exact words) and `.position`; internal `mappingPosition` (used by the repairing lexer); `BidiMarker.name` (`RLM`…`PDI`); `ScalarName` (`U+XXXX`, uppercase, ≥ 4 digits). |
| `Sources/GikhCore/SpellingTable.swift` | `SpellingTable`: rows plus an index keyed by exact scalars (`[Unicode.Scalar]`, never `String ==`); `init(rows:)` throws `duplicateVariant` for the first repeated variant; `none`; `generate(from:)` (entries in order, variants in order, first wins); `compiled` (from `compiledRows`, `preconditionFailure` if invalid, as the keyword table does); `official(forVariant:)`; `swiftSource()` byte for byte as §9. |
| `Sources/GikhCore/Generated/CompiledSpellingTable.swift` | Generated from the real `lexicon/` with `gikh lexicon --spelling-table lexicon` (926 rows, 933 lines). W05.8 confirms it is current. |
| `Sources/GikhCore/RepairingLexer.swift` | `lexRemovingMarkersInsideTokens`: the retry loop of §4.2 on the public `lex` (no change to `ModeBLexerCore`), an input-offset array kept in step with each removal, other errors rethrown with positions mapped to the input; `inputPosition(of:)`. |
| `Sources/GikhCore/ModeBFormatter.swift` | `format` (lex with an empty keyword table → spell → annotate); the spelling step (presentation forms, mark order, variants by `HebrewText.wordRanges` on the normalized word, changes with input positions); the annotator, a direct transcription of §2.9 (A1–A5, B1–B2, C1–C3); the left-to-right-letter test of §2.5; `BuildForm.firstDifference` (scalar comparison, position in the input; end of input if it is a prefix) and `errorLine`. |
| `Sources/GikhCore/CToB.swift` | §5.3: exact header check; `SlashFlip.toModeB`; swift-syntax walk of the Mode C text (UTF-8 → scalar offsets, map columns in UTF-8 bytes); restores `module`/`fallback` entries (text must match, every entry must be used), keyword tokens, `#`+word keywords (see choice 1), `Type`/`Protocol` member names; applies replacements to the flipped body; ends with `format(_, spellings: .none)`. |
| `Sources/GikhCore/Verify.swift` | `VerifyProblem.message` (§6.2, exact); `Verifier.verify`: repairing lex → removed markers → spelling changes (mapped to input positions) → marker gaps (no-marker case, at most one misplaced problem per line) → B→C→B only when nothing else was found (byte comparison; a token walk names the first change). Problems sorted by (offset, kind order). |
| `Sources/gikh/FormatCommands.swift` | `gikh fmt <path>...` (in place, atomic, only changed files), `gikh fmt -`, `gikh verify <path>...` (files, recursive directories skipping `.build` and dot-directories, scalar-sorted, per-file fallback table = built-in + nearest `gikh-fallbacks.yaml`, summary line, exits 0/1/64), `gikh to-yiddish <file.swift>`, `requireBuildForm`. |
| `Sources/gikh/main.swift` | Cases `fmt`, `verify`, `to-yiddish`; usage lines. |
| `Sources/gikh/BuildCommands.swift` | `modeC(_:)` (shared by `transpile-for-build` and `compile`) calls `requireBuildForm(source, input:)` right after reading and decoding the input, before fallbacks are loaded and before B→C. |
| `Sources/gikh/LexiconCommand.swift` | `--spelling-table <dir>` (lexicon load errors to standard error, exit 1; else the source on standard output). |
| `docs/fmt-and-verify.md` | Implementation notes in §5.3 (steps 3.2 and 5), §6.1, §6.5, §10. See section 5. |
| `Spikes/…` (6 `.gikh` files, `README.md`) | The proposed lock change, section 4. |

## 2. Build and tests

```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (4.63 sec)

$ NO_COLOR=1 swift test -Xswiftc -warnings-as-errors        (exit 0, no ✘ line)
✔ Test theWordsFixtureQueries() passed after 0.361 seconds.
✔ Suite W02_0_LexiconLoading passed after 1.838 seconds.
✔ Test run with 321 tests in 32 suites passed after 1.841 seconds.
```

321 = 275 earlier + 46 W05. The 46 W05 tests passed on their first run against this code.

## 3. Check scripts

W05 scripts run from `.worktrees/w05-checks/scripts/checks/` with `GIKH_ROOT=<this workspace>`,
`NO_COLOR=1`:

| Script | Exit | Last line |
|---|---|---|
| W05.1 | 0 | `81 files: the second run changed none; the first run changed all 20 fmt inputs` |
| W05.2 | 0 | `gikh fmt - reproduced the .expected bytes of 19 fixtures (letters replaced by U+05D0 on both sides)` |
| W05.3 | 0 | `all four W04 build fixtures round-trip byte for byte through the real tool` |
| W05.4 | **1** | `gikh verify on gikh fmt output exited 1, expected 0 (1 problems in 1 of 20 files)`: a **script bug**, section 6.1 |
| W05.5 | 0 | `prepared text: 12 U+05F4 and 12 U+0022 in order, output is the input plus markers only` |
| W05.6 | 0 | `the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged` |
| W05.8 | 0 | `compiled spelling table is current (933 lines)` |

W05.4 passed all of its steps before the failing one: the locked suite (10 tests), the four
problem files (`unformatted: 1 expected lines found …`, `misplaced: 3 …`, `inside-token: 1 …`,
`presentation-form: 2 …`) and the real-variant file
(`…/realvariant.gikh:1:7: non-official spelling "מיטטיפ"; the official spelling is "מיטטיפּ"`). The
usage step after the failing one was run by hand: `gikh verify` with no argument exits 64; with an
existing `x.txt` exits 64.

Earlier checks (each run directly with bash, `GIKH_ROOT` set, on the final tree with the Spikes
change):

| Check | Exit | Last line |
|---|---|---|
| W00.1 | 0 | `Build complete! (3.94 sec)` |
| W00.2 | 0 | `runner self-test passed` |
| W00.3 | 1 | `lock: 80 problem(s); first: locked file changed without a manifest update: Spikes/README.md` — expected: the 66 unlocked W05 test files, the 7 authorized Spikes files as "changed without a manifest update" and the same 7 again as "uncommitted change to a locked path". Nothing else. |
| W00.4 | 0 | `task files valid; validator self-test passed` |
| W00.5 | 0 | `ladder complete, marker present, decision template present` |
| W00.6 | 0 | `w00-done tagged; pushed attempt-003 contains it` |
| W00.7 | 1 | `321 tests ran; scripts/test-counts/ expects exactly 275` — expected: the W05 count file (46) is not added yet; 275 + 46 = 321 |
| W01.1 | 0 | `Spikes/names builds with warnings as errors; target ״פרוב־מאדול exists and is imported by name` |
| W01.2 | 0 | `Spikes/names builds: Date is available to פרוב through ״יסוד alone` |
| W01.3 | 0 | `פרוב ran and printed exactly expected-output.txt` |
| W01.3b | 0 | `names with ״ and ־ are declared, used, compiled and run` |
| W01.4 | 0 | `plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged` |
| W01.5 | 0 | `gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source` |
| W01.7 | 0 | `both builds failed and named the .gikh file and line of the deliberate error` |
| W01.tag, W02.tag, W03.tag | 0 | `w0N-done tagged; pushed attempt-003 contains it` |
| W02.0–W02.8, W02.11–W02.14 | 0 | `<n> W02_N_ tests ran and passed` (25, 13, 7, 5, 12, 6, 14, 14, 15, 9, 9, 7, 8) |
| W02.9 | 0 | `lexicon/ loads cleanly` |
| W02.10 | 0 | `lexicon: the keyword entries build a table with no collision and no missing word` |
| W03.0–W03.6 | 0 | `<n> W03_N_ tests ran and passed` (12, 25, 13, 12, 7, 4, 8) |
| W03.7 | 0 | `compiled keyword table is current (122 lines)` |
| W04.0 | 0 | `12 W04_0_ tests ran and passed` |
| W04.1 | 0 | `6 goldens type-check against the prelude modules` |
| W04.2 | 0 | `negative control: problems.yaml was refused with exit 1` |
| W04.3 | 0 | `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines` |
| W04.4 | 0 | `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind` |
| W04.5 | 0 | `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13` |
| W04.6 | 0 | `all five fixture builds behaved as required and left every file outside .build/ unchanged` |

**W04 build fixtures:** W04.4, W04.5 and W04.6 build all four through the build-form check, so
they are in build form as locked (FV §8.1). W05.3 round-trips all four byte for byte.

**Tree state after the runs:** `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d`
prints nothing. I removed the build output the W01 checks and the two `build.sh` runs left
(`Spikes/{names,plugin-hello,plugin-error,xcode-error,xcode-hello,xcode-yiddish}/.build`, and the
three generated `.xcodeproj` directories). `git status --porcelain --ignored Spikes` matches the state
right after formatting. `python3 -I scripts/testlock.py verify --tree-only`:
73 problems. 66 are `file is not locked:` for exactly the 66 W05 files under
`Tests/Fixtures/W05/` and `Tests/GikhCoreTests/W05*`. 7 are `locked file changed without a manifest
update:` for `Spikes/README.md` and the six spike `.gikh` files. There is nothing else.

## 4. Proposed lock changes (Spikes, for independent review)

### 4.1 Why the change is necessary

With `requireBuildForm` in place, each original file is refused before B→C. Exact output of
`gikh transpile-for-build <file> <tmp>/x.swift` on the originals (each exit 1, nothing written):

```
…/Spikes/plugin-hello/Sources/hello/main.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt …/Spikes/plugin-hello/Sources/hello/main.gikh
…/Spikes/compile-hello/hello.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt …/Spikes/compile-hello/hello.gikh
…/Spikes/plugin-error/Sources/hello/main.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt …/Spikes/plugin-error/Sources/hello/main.gikh
…/Spikes/xcode-hello/Sources/hello.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt …/Spikes/xcode-hello/Sources/hello.gikh
…/Spikes/xcode-error/Sources/error.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt …/Spikes/xcode-error/Sources/error.gikh
…/Spikes/xcode-yiddish/Sources/אפליקאציע.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt …/Spikes/xcode-yiddish/Sources/אפליקאציע.gikh
```

(`…` = `/Users/yankee/Documents/Projects/gikh/.worktrees/w05-impl`.) The plugin and
`gikh compile` would print the same lines, so W01.4, W01.5, W01.6, W01.7 and W01.8 would all fail.

### 4.2 How the files were produced

`.build/debug/gikh fmt <the six files>` (exit 0, nothing printed), with the compiled spelling table
of the real lexicon. Nothing was edited by hand. A second `gikh fmt` on the six spike directories
changed nothing. `Spikes/README.md` gained one sentence in its introduction: "Since W05 the six
`.gikh` files are in fmt form (written by `gikh fmt`, never by hand; docs/fmt-and-verify.md §8.3):
every line carries its bidi markers, and the build tools refuse a file that is not in build form."
Nothing else under `Spikes/` changed.

### 4.3 Identifiers renamed by fmt (spelling variants → official spelling)

| Variant | Official | Scalars added | Files |
|---|---|---|---|
| `נאמען` | `נאָמען` | U+05B8 after the א | plugin-hello (3×), plugin-error (3×) |
| `צאל` | `צאָל` | U+05B8 after the א | compile-hello (3×), plugin-error (2×), xcode-error (1×) |
| `״העלא־אפ` | `״העלא־אַפּ` | U+05B7 after the א, U+05BC after the פ | xcode-hello, xcode-yiddish (the `App` struct) |
| `״פעלער־אפ` | `״פעלער־אַפּ` | U+05B7, U+05BC (same word `אפ`) | xcode-error (the `App` struct) |

String text and comments are never spelled, so `"ניט קיין צאל"` in the two error spikes keeps
`צאל`. **Dependencies:** nothing depends on these names. A grep of `Spikes/` and
`scripts/` for the old names finds only `Spikes/names/` (its own `.swift` sources, untouched) and
`Spikes/xcode-yiddish/project.yml` and `build.sh`. Those name the *project, target and product*
`״העלא־אפ`, not the Swift struct, so `״העלא־אפ.app` is still the product name (confirmed by the build
below). No `expected-output.txt` contains a renamed word: the outputs are `שלום, גיך!` and
`גיך 1`/`גיך 2`/`גיך 3`, from string text. No check names any of the identifiers.

### 4.4 Each file, scalar by scalar

Each formatted file is listed line by line. Bidi markers are written as `⟨RLM⟩ ⟨RLI⟩ ⟨LRI⟩ ⟨FSI⟩ ⟨PDI⟩`
and combining points as `⟨U+05XX⟩`; every other scalar is shown raw. Compared with the original,
each line differs only by the markers shown and the points of section 4.3. Whitespace, line ends,
comments, strings and every other scalar are unchanged. The scalar counts confirm it: after − before
= markers added + points added, exactly.

#### `Spikes/plugin-hello/Sources/hello/main.gikh`

Lines: 12 before, 12 after (final LF: True / True). Markers added: 47 (RLM 12, RLI 9, LRI 7, FSI 2, PDI 17). Scalars: 244 -> 294.

```
 1  ⟨RLM⟩⟨RLI⟩// Mode C (valid Swift with Yiddish names), built through GikhPlugin.
 2  ⟨RLM⟩
 3  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״באגריסונג {⟨PDI⟩
 4  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩let⟨PDI⟩ נא⟨U+05B8⟩מען: ⟨LRI⟩String⟨PDI⟩⟨PDI⟩
 5  ⟨RLM⟩
 6  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩func⟨PDI⟩ טעקסט() -> ⟨LRI⟩String⟨PDI⟩ {⟨PDI⟩
 7  ⟨RLM⟩        ⟨RLI⟩⟨FSI⟩"שלום, /(נא⟨U+05B8⟩מען)!"⟨PDI⟩⟨PDI⟩
 8  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
 9  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
10  ⟨RLM⟩
11  ⟨RLM⟩⟨RLI⟩⟨LRI⟩let⟨PDI⟩ באגריסונג = ״באגריסונג(נא⟨U+05B8⟩מען: ⟨FSI⟩"גיך"⟨PDI⟩)⟨PDI⟩
12  ⟨RLM⟩⟨RLI⟩⟨LRI⟩print⟨PDI⟩(באגריסונג.טעקסט())⟨PDI⟩
```

#### `Spikes/compile-hello/hello.gikh`

Lines: 15 before, 15 after (final LF: True / True). Markers added: 60 (RLM 15, RLI 12, LRI 10, FSI 1, PDI 22). Scalars: 236 -> 299.

```
 1  ⟨RLM⟩⟨RLI⟩// Mode C, a complete program for `gikh compile`.
 2  ⟨RLM⟩
 3  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״צײלער {⟨PDI⟩
 4  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ צא⟨U+05B8⟩ל = 0⟨PDI⟩
 5  ⟨RLM⟩
 6  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩mutating⟨PDI⟩ ⟨LRI⟩func⟨PDI⟩ צײלן() -> ⟨LRI⟩Int⟨PDI⟩ {⟨PDI⟩
 7  ⟨RLM⟩        ⟨RLI⟩צא⟨U+05B8⟩ל += 1⟨PDI⟩
 8  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩return⟨PDI⟩ צא⟨U+05B8⟩ל⟨PDI⟩
 9  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
10  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
11  ⟨RLM⟩
12  ⟨RLM⟩⟨RLI⟩⟨LRI⟩var⟨PDI⟩ צײלער = ״צײלער()⟨PDI⟩
13  ⟨RLM⟩⟨RLI⟩⟨LRI⟩for⟨PDI⟩ _ ⟨LRI⟩in⟨PDI⟩ 0..<3 {⟨PDI⟩
14  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩print⟨PDI⟩(⟨FSI⟩"גיך /(צײלער.צײלן())"⟨PDI⟩)⟨PDI⟩
15  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `Spikes/plugin-error/Sources/hello/main.gikh`

Lines: 9 before, 9 after (final LF: True / True). Markers added: 39 (RLM 9, RLI 7, LRI 7, FSI 2, PDI 14). Scalars: 217 -> 261.

```
 1  ⟨RLM⟩⟨RLI⟩// Mode C with one deliberate type error on line 7.
 2  ⟨RLM⟩
 3  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״באגריסונג {⟨PDI⟩
 4  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩let⟨PDI⟩ נא⟨U+05B8⟩מען: ⟨LRI⟩String⟨PDI⟩⟨PDI⟩
 5  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
 6  ⟨RLM⟩
 7  ⟨RLM⟩⟨RLI⟩⟨LRI⟩let⟨PDI⟩ צא⟨U+05B8⟩ל: ⟨LRI⟩Int⟨PDI⟩ = ⟨FSI⟩"ניט קיין צאל"⟨PDI⟩ // DELIBERATE-ERROR
 8  ⟨RLM⟩⟨RLI⟩⟨LRI⟩let⟨PDI⟩ באגריסונג = ״באגריסונג(נא⟨U+05B8⟩מען: ⟨FSI⟩"גיך"⟨PDI⟩)⟨PDI⟩
 9  ⟨RLM⟩⟨RLI⟩⟨LRI⟩print⟨PDI⟩(באגריסונג.נא⟨U+05B8⟩מען, צא⟨U+05B8⟩ל)⟨PDI⟩
```

#### `Spikes/xcode-hello/Sources/hello.gikh`

Lines: 22 before, 22 after (final LF: True / True). Markers added: 101 (RLM 22, RLI 18, LRI 21, FSI 1, PDI 39). Scalars: 389 -> 492.

```
 1  ⟨RLM⟩⟨RLI⟩// Mode C: a SwiftUI app with Yiddish names, built through GikhPlugin inside Xcode.
 2  ⟨RLM⟩
 3  ⟨RLM⟩⟨RLI⟩⟨LRI⟩import⟨PDI⟩ ⟨LRI⟩SwiftUI⟨PDI⟩⟨PDI⟩
 4  ⟨RLM⟩
 5  ⟨RLM⟩⟨RLI⟩⟨LRI⟩@main⟨PDI⟩⟨PDI⟩
 6  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״העלא־א⟨U+05B7⟩פ⟨U+05BC⟩: ⟨LRI⟩App⟨PDI⟩ {⟨PDI⟩
 7  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ ⟨LRI⟩body⟨PDI⟩: ⟨LRI⟩some⟨PDI⟩ ⟨LRI⟩Scene⟨PDI⟩ {⟨PDI⟩
 8  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩WindowGroup⟨PDI⟩ {⟨PDI⟩
 9  ⟨RLM⟩            ⟨RLI⟩״באגריסונג()⟨PDI⟩
10  ⟨RLM⟩        ⟨RLI⟩}⟨PDI⟩
11  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
12  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
13  ⟨RLM⟩
14  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״באגריסונג: ⟨LRI⟩View⟨PDI⟩ {⟨PDI⟩
15  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩let⟨PDI⟩ טעקסט = ⟨FSI⟩"שלום, גיך!"⟨PDI⟩⟨PDI⟩
16  ⟨RLM⟩
17  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ ⟨LRI⟩body⟨PDI⟩: ⟨LRI⟩some⟨PDI⟩ ⟨LRI⟩View⟨PDI⟩ {⟨PDI⟩
18  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩Text⟨PDI⟩(טעקסט)⟨PDI⟩
19  ⟨RLM⟩            ⟨RLI⟩.⟨LRI⟩font⟨PDI⟩(.⟨LRI⟩largeTitle⟨PDI⟩)⟨PDI⟩
20  ⟨RLM⟩            ⟨RLI⟩.⟨LRI⟩padding⟨PDI⟩(60)⟨PDI⟩
21  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
22  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `Spikes/xcode-error/Sources/error.gikh`

Lines: 22 before, 22 after (final LF: True / True). Markers added: 102 (RLM 22, RLI 18, LRI 21, FSI 2, PDI 39). Scalars: 397 -> 502.

```
 1  ⟨RLM⟩⟨RLI⟩// Mode C: a SwiftUI app with one deliberate type error on line 16.
 2  ⟨RLM⟩
 3  ⟨RLM⟩⟨RLI⟩⟨LRI⟩import⟨PDI⟩ ⟨LRI⟩SwiftUI⟨PDI⟩⟨PDI⟩
 4  ⟨RLM⟩
 5  ⟨RLM⟩⟨RLI⟩⟨LRI⟩@main⟨PDI⟩⟨PDI⟩
 6  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״פעלער־א⟨U+05B7⟩פ⟨U+05BC⟩: ⟨LRI⟩App⟨PDI⟩ {⟨PDI⟩
 7  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ ⟨LRI⟩body⟨PDI⟩: ⟨LRI⟩some⟨PDI⟩ ⟨LRI⟩Scene⟨PDI⟩ {⟨PDI⟩
 8  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩WindowGroup⟨PDI⟩ {⟨PDI⟩
 9  ⟨RLM⟩            ⟨RLI⟩״באגריסונג()⟨PDI⟩
10  ⟨RLM⟩        ⟨RLI⟩}⟨PDI⟩
11  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
12  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
13  ⟨RLM⟩
14  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״באגריסונג: ⟨LRI⟩View⟨PDI⟩ {⟨PDI⟩
15  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩let⟨PDI⟩ טעקסט = ⟨FSI⟩"שלום, גיך!"⟨PDI⟩⟨PDI⟩
16  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩let⟨PDI⟩ צא⟨U+05B8⟩ל: ⟨LRI⟩Int⟨PDI⟩ = ⟨FSI⟩"ניט קיין צאל"⟨PDI⟩ // DELIBERATE-ERROR
17  ⟨RLM⟩
18  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ ⟨LRI⟩body⟨PDI⟩: ⟨LRI⟩some⟨PDI⟩ ⟨LRI⟩View⟨PDI⟩ {⟨PDI⟩
19  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩Text⟨PDI⟩(טעקסט)⟨PDI⟩
20  ⟨RLM⟩            ⟨RLI⟩.⟨LRI⟩padding⟨PDI⟩(60)⟨PDI⟩
21  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
22  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `Spikes/xcode-yiddish/Sources/אפליקאציע.gikh`

Lines: 22 before, 22 after (final LF: True / True). Markers added: 101 (RLM 22, RLI 18, LRI 21, FSI 1, PDI 39). Scalars: 409 -> 512.

```
 1  ⟨RLM⟩⟨RLI⟩// Mode C: a SwiftUI app in a target and product with Yiddish names, built through GikhPlugin.
 2  ⟨RLM⟩
 3  ⟨RLM⟩⟨RLI⟩⟨LRI⟩import⟨PDI⟩ ⟨LRI⟩SwiftUI⟨PDI⟩⟨PDI⟩
 4  ⟨RLM⟩
 5  ⟨RLM⟩⟨RLI⟩⟨LRI⟩@main⟨PDI⟩⟨PDI⟩
 6  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״העלא־א⟨U+05B7⟩פ⟨U+05BC⟩: ⟨LRI⟩App⟨PDI⟩ {⟨PDI⟩
 7  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ ⟨LRI⟩body⟨PDI⟩: ⟨LRI⟩some⟨PDI⟩ ⟨LRI⟩Scene⟨PDI⟩ {⟨PDI⟩
 8  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩WindowGroup⟨PDI⟩ {⟨PDI⟩
 9  ⟨RLM⟩            ⟨RLI⟩״באגריסונג()⟨PDI⟩
10  ⟨RLM⟩        ⟨RLI⟩}⟨PDI⟩
11  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
12  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
13  ⟨RLM⟩
14  ⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״באגריסונג: ⟨LRI⟩View⟨PDI⟩ {⟨PDI⟩
15  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩let⟨PDI⟩ טעקסט = ⟨FSI⟩"שלום פ⟨U+05BF⟩ון ״העלא־אפ!"⟨PDI⟩⟨PDI⟩
16  ⟨RLM⟩
17  ⟨RLM⟩    ⟨RLI⟩⟨LRI⟩var⟨PDI⟩ ⟨LRI⟩body⟨PDI⟩: ⟨LRI⟩some⟨PDI⟩ ⟨LRI⟩View⟨PDI⟩ {⟨PDI⟩
18  ⟨RLM⟩        ⟨RLI⟩⟨LRI⟩Text⟨PDI⟩(טעקסט)⟨PDI⟩
19  ⟨RLM⟩            ⟨RLI⟩.⟨LRI⟩font⟨PDI⟩(.⟨LRI⟩largeTitle⟨PDI⟩)⟨PDI⟩
20  ⟨RLM⟩            ⟨RLI⟩.⟨LRI⟩padding⟨PDI⟩(60)⟨PDI⟩
21  ⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
22  ⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

Arithmetic check (after − before = markers + points): plugin-hello 294 − 244 = 47 + 3; compile-hello
299 − 236 = 60 + 3; plugin-error 261 − 217 = 39 + 5; xcode-hello 492 − 389 = 101 + 2; xcode-error
502 − 397 = 102 + 3; xcode-yiddish 512 − 409 = 101 + 2. Line counts are unchanged (12, 15, 9, 22, 22,
22), every final LF is kept, and so every line number is unchanged.

### 4.5 Proof that behaviour is unchanged

1. **Mode C differs only by the renames.** I produced Mode C of the *originals* with the W04 tool (no
   build-form check; `.worktrees/w04-followups/.build/debug/gikh`, whose `CompiledKeywordTable.swift`
   is byte-identical to this workspace's) and Mode C of the *formatted* files with this tool, then
   diffed them from line 2 on (line 1 is the `#sourceLocation` header naming the path). The only
   differing lines are the ones holding a renamed identifier, and each changes only that
   identifier, for example:
   ```
   plugin-error  7  < let צאל: Int = "ניט קיין צאל" // DELIBERATE-ERROR
                    > let צאָל: Int = "ניט קיין צאל" // DELIBERATE-ERROR
   xcode-error   6  < struct ״פעלער־אפ: App {
                    > struct ״פעלער־אַפּ: App {
   ```
   The full diff: plugin-hello lines 4, 7, 11; compile-hello 4, 7, 8; plugin-error 4, 7, 8, 9;
   xcode-hello 6; xcode-error 6, 16; xcode-yiddish 6. In every case the rename is consistent
   within its file, and all the names are file-local.
2. **Expected outputs:** W01.4 (`plugin-hello` printed exactly `expected-output.txt` through
   `swift build`) and W01.5 (`gikh compile` of `compile-hello` printed exactly
   `expected-output.txt`) pass.
3. **Deliberate errors, same lines:** W01.7 passes:
   `swift build: error is reported at main.gikh:7: …/Spikes/plugin-error/Sources/hello/main.gikh:7:21: error: cannot convert value of type 'String' to specified type 'Int'`
   and
   `xcodebuild: error is reported at error.gikh:16: …/Spikes/xcode-error/Sources/error.gikh:16:25: error: cannot convert value of type 'String' to specified type 'Int'`.
   Lines 7 and 16 are the `// DELIBERATE-ERROR` lines, as before. Each such line still ends in
   `// DELIBERATE-ERROR` because a `//` line gets no closing PDI (A5). The columns are scalar
   columns of the formatted line, so they include the markers before the error.
4. **Xcode apps (W01.6, W01.8 not run, GUI):** `Spikes/xcode-hello/build.sh` and
   `Spikes/xcode-yiddish/build.sh` (command-line `xcodegen` + `xcodebuild`, warnings as errors via
   project.yml) both exit 0 and print `…/XcodeHello.app` and `…/״העלא־אפ.app`. Neither app was
   launched. Their output was removed afterwards. Launch and screenshot still need W01.6 and
   W01.8.
5. **Not verify-clean, by design:** the spikes keep English keywords, so `gikh verify` reports them
   (FV §8.3). Repository-wide verify must leave `Spikes/` out (FV §6.5).

## 5. Choices the design and tests did not settle (also written into `docs/fmt-and-verify.md`)

1. **C→B restores `#` + word keywords** (`#selector`, `#keyPath`, `#colorLiteral`,
   `#fileLiteral`, `#imageLiteral`). swift-syntax 604 reads these as a `pound` token and an
   identifier (a macro expansion), not as one keyword token, so the design's list of keyword token
   kinds (§5.3 step 3.2) misses them. *Evidence:* with the design's literal list (built temporarily
   and then restored; `CToB.swift` was `cmp`-checked identical to the kept copy), a correct Yiddish
   file `⟨RLM⟩⟨RLI⟩לאז א = #סעלעקטאָר(ב)⟨PDI⟩` fails verify with
   `y.gikh:1:13: B→C→B changes "סעלעקטאָר" to "selector"`. With the rule it round-trips byte for
   byte (also through `transpile-for-build` + `to-yiddish` + `cmp`). The rule is: a `pound` with no
   trivia before the next identifier/keyword token, and `#` + that text is a row's English. *Alternatives:*
   the design's literal list, which breaks valid Yiddish code; or re-lexing Mode C with the Mode B
   lexer, which is a larger change. *Consequence:* a Latin `#selector` in Mode B is reported
   by verify as a Latin keyword (FV §5.4 table). That is the W05.4 failure of section 6.1.
2. **C→B, a lex failure in its final `format` step** is thrown as `CToBError.slashes(e)`
   (`CToBError` has no other text-level case and its cases are fixed by the tests). Unreachable for
   Mode C that B→C wrote. *Alternative:* a new case, which would change a public enum the
   tests fingerprint.
3. **Mark-order detection** works on the word after presentation forms are decomposed (the runs
   `normalize` sorts) and reports at the input scalar the letter came from. *Alternative:* the
   input as written (the reference implementation does this). The two differ only when a
   presentation form is followed by further marks, and mine matches exactly what normalization
   changes.
4. **`roundTripChanges` naming:** both texts are lexed with the empty table, so the token named for
   `#selector` is the word after `#`. If only markers differ (unreachable when items 1–4 of §6.1
   found nothing), the problem is `roundTripChanges(from: "", to: "")` at the first differing
   scalar.
5. **Positions of B→C/C→B failures in verify:** `bToCFailed` at the lexer error or the directive's
   `#` (the test requires 1:3); `cToBFailed(sourceMapMismatch(e))` at `e.gikhLine:e.gikhColumn`;
   other `cToBFailed` at 1:1.
6. **`gikh fmt` with a missing path:** `<path>:1:1: error: no such file or directory` on standard
   error, exit 1, other files still formatted. `gikh verify`: a missing path counts in `<n>` and `<k>`.
   A path named twice is checked once. An option, including `-` mixed with paths, is a usage error (64).
7. **verify with an unloadable `gikh-fallbacks.yaml`:** the file gets only the
   `<yaml>:<line>:1: cannot load fallback table` line, with `<line>` from the YAML error (1 if
   none), and is not checked further (its tables are unknown). Each fallback file is loaded once.
8. **`gikh to-yiddish` messages** (design said only `gikh: <message>`): listed in FV §10.
9. **`requireBuildForm` runs inside the shared `modeC(_:)`**, after the extension, readability and
   UTF-8 checks and before fallbacks are loaded. Lexer errors use W04's existing `BToCError`
   wording (FV §7: "as BC §8.1 already says"), not §6.3's.
10. **verify uses the empty-table lexer** (`ModeBFormatter.lexer`) for its repairing lex, as §6.1
    says. The test of the repairing lexer itself uses T5, which the API allows.

DECISIONS.md was not edited: I could not tell which D-number is free while other work runs in
parallel. **The orchestrator should record choices 1, 2 and 9 as a D-entry** (1 changes what
the design says).

## 6. Where a test, fixture, script or the design is wrong

### 6.1 `W05.4.sh`: the "fmt output passes" step uses a fixture with a Latin keyword of the real table (script bug)

- **File/lines:** `.worktrees/w05-checks/scripts/checks/W05.4.sh`. The decode step (lines 103–107)
  copies *every* `Tests/Fixtures/W05/fmt/*.gikh` into `fmtdir`. The pass step (lines 200–215) runs
  the real `gikh fmt` + `gikh verify` on it and requires exit 0 and `verified 20 files: no problems`.
- **What happens:** `gikh verify` prints
  `…/fmtdir/ltr-runs.gikh:5:26: B→C→B changes "selector" to "סעלעקטאָר"` and
  `1 problems in 1 of 20 files`, exit 1.
- **Why the script is wrong:** `fmt/ltr-runs.gikh` writes `#selector` in Latin. The fixture was
  written for the W05 fixture lexicon, which has no `#selector` row. In the real compiled keyword
  table, `#selector` is a keyword (row `english: "#selector"`). A keyword typed in Latin cannot
  survive B→C→B, and FV §5.4 says `verify` must report it. So this one fixture is not
  verify-clean under the real tables, and "fmt output of every fixture passes verify with the real
  tool" is false for it. The checks report already says the real lexicon can add problems
  (ambiguity 1), but it did not apply that to the pass step. The locked Swift test with the
  fixture tables (`verifyPassesOnFmtOfEveryInputOfTheIdempotenceCorpus`) passes on `ltr-runs`.
- **Fix I would make:** in the decode step, leave `ltr-runs.gikh` out of `fmtdir`. The pass
  then expects `verified 19 files: no problems`; `nfmt` comes from the count printed, so print it
  after the exclusion. Add a comment: "ltr-runs writes `#selector` in Latin, a keyword of the real
  table (FV §5.4)". *Alternative:* keep it and accept exactly that one line, which is weaker.
  Do not fix this in C→B: the design's literal rule breaks valid Yiddish `#…` keywords
  (choice 1).

### 6.2 The design (§5.3 step 3.2)

The list of `#` keyword tokens misses the five `#`-words that swift-syntax tokenizes as a macro
expansion. Fixed in the doc and the code (choice 1). The design report's claim that the reference
C→B is correct holds only for the fixture lexicon.

### 6.3 Tests and fixtures

I found no error in the locked tests or fixtures.

## 7. Known limits

- `verify`'s B→C→B uses the compiled keyword table and the file's fallback table. W07's additional
  English rewrites must be recorded as `fallback` map entries (FV §5.2), or C→B cannot undo them.
- The repairing lexer is O(n·k) for k markers inside tokens (FV §4.2). This is fine for real files.
- `gikh fmt` writes with `Data.write(options: .atomic)`, which replaces the file. Extended
  attributes and permissions other than the default are not preserved.
- `gikh verify` follows symbolic links to directories and does not detect link cycles.
- W05.7 (GUI evidence) is not done; it is on hold by design.

VERDICT: DONE — 321 tests pass
