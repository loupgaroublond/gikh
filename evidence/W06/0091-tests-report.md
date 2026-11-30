# Task 0091: tests for the small points of the W06 review (tests first)

**Author:** tests-0091 (claude-opus-5-5), tests author only; no implementation. Workspace
`.worktrees/t0091`.

**Inputs read:**
- `tasks/0091-w06-review-small-points.md`;
- `evidence/W06/review.md` (F5, N1, N2, N4) and `review-2.md` (N2);
- `evidence/W06/0089-implementation-report.md` §7 note 1;
- `docs/a-to-b.md` §4.5, §5.3, §6.4, §7, §8.3;
- `docs/mode-b-lexer.md` §4.5 and §7.1;
- D-0051 to D-0054;
- `AToBConverter`, `BToAConverter`, `ABNames`, `CompilerIndex`, `IndexStoreLibrary`, `ProjectDictionaryWriter`, `ProjectDictionaryLoader`, `YAMLFile`, `TranspileCommands`;
- the W06 tests, fixtures and checks (read only).

## 0. Summary

| Point | Covered by | At head | With a prototype fix (scratch copy) |
|---|---|---|---|
| F5: unusable `--index-store` | `scripts/checks/W06.9.sh` F5a, F5b | exit 1 ("cannot read the index store …") | passes |
| N4: empty project dictionary | W06_11_ (5 cases), W06.9.sh N4 | `wrongType … names … list` | passes |
| N2: platform names in availability | W06_11_ (4 tests) | `macOS` → `מעק־אס` in `#available(…)` and in Mode C | passes |
| Warning positions of B→A | W06_11_ (2 tests) | fmt-text positions (19:25, not 19:23; 1:14, not 1:11) | passes |
| N1: hexadecimal literals | recommendation (§5), no test | — | — |

**The Swift tests are HELD**, not active: `Tests/Fixtures/W06/small-points/held/W06_11_SmallPoints.swift.txt`.
- They need no new declaration, but 6 of the 8 fail at head, so activating them before the fix would turn `swift test` red for every other agent.
- To activate them, copy the file unchanged to `Tests/GikhCoreTests/W06_11_SmallPoints.swift` and add `scripts/test-counts/W06-0091-small-points` holding `8`. This is a recorded lock change made with the fix, as task 0016 did with `W04_10_BaseNames`.

`W06.9.sh` is a new check. It fails at head at step 1, because the `W06_11_` suite is not yet present.

## 1. Files added

| File | What |
|---|---|
| `Tests/Fixtures/W06/small-points/held/W06_11_SmallPoints.swift.txt` | The `W06_11_SmallPoints` suite, 8 tests (one parameterized over 4 texts). Uses `W06`, and `CP` from `W06_9_Compounds.swift`. |
| `Tests/Fixtures/W06/small-points/lexicon/{canonical,suggested,candidates}.yaml` | A placeholder lexicon. Its keywords are func, let, if, else, return, guard, public and extension. Its words are available, unavailable, show, old, shown, check, int, mac, OS, i, watch, vision, tv, catalyst, swift and application, so that every platform name would translate word by word. |
| `Tests/Fixtures/W06/small-points/mode-a/availability.swift` | `@available` (versions, `introduced:`/`deprecated:`/`message:`, `iOSApplicationExtension, unavailable`, `swift 6`), `@backDeployed(before:)`, `if #available`, `if #unavailable`, `guard #available`, and the ordinary names `let macOS = 1`, `let iOS = macOS`. |
| `scripts/checks/W06.9.sh` | Check W06.9 (F5a, F5b, N4 through the real tool; runs the `W06_11_` suite first). |
| `evidence/W06/0091-tests-before-lock.sha256` | Hashes of the six files above. |
| `evidence/W06/0091-prototype.diff` | The throwaway prototype the tests were validated against (36 changed lines). For the implementer's reference only, not a prescription. |
| `evidence/W06/0091-tests-report.md` | This file. |

No existing file was changed. `python3 -I scripts/testlock.py verify` reports only the new, unlocked
files.

## 2. What each test pins

### 2.1 F5: `to-english --index-store` with no usable index (W06.9.sh)

The check makes the store's Mode B with the real `gikh to-yiddish`, then copies it as a second file,
`other.gikh`. Every run of `to-english` converts both files.

**Control:** no `--index-store`. It must exit 0. It produces 8 ambiguity warnings.

**F5a:** `--index-store <work>/nostore`, a path that does not exist. The run must meet all of these:
- it exits 0;
- `main.swift` and `other.swift` are byte-identical to the control's;
- standard error is exactly the control's lines, plus **one first line** that:
  - starts with `gikh: to-english: warning: `;
  - contains `nostore`;
- nothing is created at the path.

"Once" therefore means once per run, not once per file. There is also no `indexNotUsable` line per file, since no index was loaded.

**F5b:** no `libIndexStore.dylib`. The check sets `DEVELOPER_DIR=<work>/nodev`, a directory that does not exist, so
`/usr/bin/xcrun --find swift` fails and `IndexStoreLibrary.defaultLibraryPath()` returns nil. The
check first confirms that `xcrun` really fails under that setting. The store directory exists and is
empty. The expectations are the same as F5a, and the one line must contain `libIndexStore`.
- This answers the reviewer's "I could not hide the library to test the first case without touching the toolchain".
- The toolchain is not touched. Only the environment of one process changes.

### 2.2 N4: a project dictionary that is `format: 1` and an empty `names:`

**My recommendation is to load it,** with no entries, rather than "the writer never produces one".

- **The writer already produces it.** `ProjectDictionary.appending([], to: nil)` returns exactly `format: 1\nnames:\n`. That is locked in `W06_0_Parts.swift:94`, and the writer's own comment calls it the skeleton. "Never write" cannot be made true of an API whose locked output is that text.
- **People and tools create it too.** A developer may start the file by hand, or remove the last entry. An empty dictionary is a valid state of a project. Refusing it with "`names` must be a list" helps nobody.
- **The writer already accepts it as input.** `namesIsTheOpenLastKey` accepts `names:` with nothing after it, so `to-yiddish --project` would append to such a file correctly once the loader accepts it. Today the loader refuses it first.
- **The change is safe and narrow:**
  - Only the project dictionary changes. Lexicon tier files keep refusing an empty `entries:`, as `W02_0_LexiconLoading.swift:242` locks.
  - `names: x` stays an error (`W02_6_StrictMaps.swift:345`).
  - The prototype passed all 580 tests.

**The tests:**
- **Loading (parameterized, 4 cases).** Each text below loads with no entries:
  - `format: 1\nnames:\n`;
  - `format: 1\nnames:\n# none yet\n`;
  - `format: 1\nnames: # none yet\n`;
  - `# the project's names\nformat: 1\nnames:\n\n`.
- **The skeleton.**
  - `appending([], to: nil)` loads with no entries.
  - Appending the store's two entries to the skeleton gives the store's expected dictionary fixture, byte for byte, and that result loads with 2 entries.
- **W06.9.sh N4.**
  - With a project directory holding only `format: 1\nnames:\n`, `to-english --project` exits 0 with no `error:` line.
  - `to-yiddish --project` then exits 0, and the file becomes the store's expected dictionary, byte for byte.

**For the implementer:** the one line in docs/a-to-b.md §5.3 should say that an empty `names:` is an empty dictionary.

### 2.3 N2: platform names in `#available(…)` (and the other availability forms)

**The rule pinned:**
- **Which tokens.** The platform identifiers inside the arguments of `@available(…)`, `#available(…)`,
  `#unavailable(…)` and `@backDeployed(before: …)`. In swift-syntax these are `PlatformVersionSyntax.platform`
  and the token argument of `AvailabilityArgumentSyntax`, for example `iOSApplicationExtension`.
- **A→B writes them as they are and gives no warning,** even when the lexicon has every word of them.
- **The same identifiers elsewhere are ordinary names and are translated.**
- **They come back unchanged** from B→A, and Mode C keeps them unchanged.

**Why:**
- Swift defines these names as a closed set. They are not the program's names, so no dictionary can give them a Yiddish form that the compiler still understands.
- At head, with a lexicon that has the words, A→B writes `#פאראן(מעק־אס 27, אי־אס 26, *)`. B→C then gives
  `#available(מעק־אס 27, אי־אס 26, *)`. The Swift compiler does not know `מעק־אס` as a platform, so a W04
  build fails, at best on "unrecognized platform name" under warnings-as-errors. A→B→A still round-trips, so W06's own checks never saw it.
- With the real lexicon this is latent: `watch`, `vision`, `mac`, `i` and `OS` are missing, so the names stay English and draw warnings (review N2).
- docs/a-to-b.md §4.5 says today that `@available` platform names "are translated like any name if the lexicon has them". This rule replaces that sentence for every availability form. The implementer should change §4.5.

**The tests:**
- **`theFixtureLexiconTranslatesThePlatformWordsElsewhere`** is a precondition. It passes at head.
  - `let macOS = 1; let iOS = macOS` becomes `לאז מעק־אס = 1` and `לאז אי־אס = מעק־אס`, with no warning.
  - This proves the lexicon translates these words, so the next tests have meaning.
  - It also rules out a fix that keeps the identifiers `macOS` or `iOS` everywhere: they must be kept only in their positions inside availability.
- **`aToBWritesPlatformNamesInAvailabilityAsTheyAre`** checks the A→B output with its markers removed. It must contain each of these pieces:
  - `(macOS 27, iOS 26, watchOS 26, visionOS 26, tvOS 26, macCatalyst 26, *)`;
  - `(macOS, introduced: 27, deprecated: 28, message: "old")`;
  - `(iOSApplicationExtension, unavailable)`;
  - `(swift 6)`;
  - `(before: macOS 27, iOS 26)`;
  - `#פאראן(macOS 27, iOS 26, *) {`;
  - `#נישטא(watchOS 26) {`;
  - `#פאראן(visionOS 26, *) `;
  - and `let macOS = 1` must still be translated.
- **`noAToBWarningNamesAPlatform`**: no A→B warning contains `"macOS"`, `"iOS"`, … quoted. It passes at head, because the fixture lexicon has the words. It guards against a fix that keeps the names but warns about them.
- **`availabilityRoundTripsAndModeCKeepsThePlatformNames`**:
  - A→B→A is byte-exact, with no B→A warning;
  - `BToC.transpile` of the A→B output contains `#available(macOS 27, iOS 26, *) {`, `#unavailable(watchOS 26) {`, `#available(visionOS 26, *) `, the `@available` version list and `(before: macOS 27, iOS 26)`.

**What the tests deliberately do not pin:** the attribute name itself. `@available` becomes `@פאראן` when
the lexicon has `available`. That is §7 observation 1 below.

### 2.4 B→A warning positions are positions in the input

docs/a-to-b.md §7 already says "the position is the start of the name in the input file". At head, B→A
reports positions in the text after its own `fmt`. For an input that is not in fmt form, those
positions differ from the input's (0089 report §7 note 1; review-2 N2).

**`storeWarningsOfAnInputWithNoMarkersAreAtTheirPlaceInTheInput`.** The input is the store's golden Mode B with all bidi markers removed.
- **Preconditions, which pass at head:**
  - the input differs from the golden file;
  - `ModeBFormatter.format(input, …)` gives the golden file byte for byte;
  - B→A of the input gives the same text as B→A of the golden file.
- **The checks:**
  - The four warnings are `W06.storeAmbiguityWarnings` with each column reduced by 2 (each line of the golden file starts with two markers): **19:23, 20:25, 21:43, 21:67**, also written as literals. At head they are 19:25, 20:27, 21:45 and 21:69.
  - For each warning, `line:column`, `offset` (scalars) and `utf8Offset` all point at the label `פון` in the input.
  - B→A of the golden file still gives the locked fmt-form positions.

**`aWarningAfterAWordFmtRespellsIsAtItsPlaceInTheInput`.** This uses the compounds tables (`CP`). The input has no markers:

```
לאז צאל = זאך
לאז זאך = 1
```

- `צאל` is a recorded variant of `צאָל`, which is one scalar longer. `זאך` has no English.
- Precondition: fmt makes exactly one spelling change.
- The two `untranslatedYiddish` warnings must be at **1:11** and **2:5**. At head they are 1:14 and 2:7.
- Their `offset` and `utf8Offset` must point at `זאך` in the input.
- This catches a mapping that only subtracts markers.

## 3. Evidence

All commands were run with `NO_COLOR=1`. Logs are in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0091/`.

**At head, in the workspace,** with the held suite not active:

```
$ swift build --build-tests -Xswiftc -warnings-as-errors        → Build complete!
$ swift test --skip-build --skip '\.W08_'
✔ Test run with 572 tests in 73 suites passed            (570 + the 2 of task 0113)
$ GIKH_ROOT=$PWD bash scripts/checks/W06.9.sh             → exit 1
the W06_11_ tests failed or crashed (swift test exit 1)
```

**The held suite active at head.** I activated it before holding it, in this workspace and in a scratch
copy with the real sources. That gives 580 tests: 572 pass and 6 of the 8 new tests fail, with 39 issues:

```
✘ aProjectDictionaryWithAnEmptyNamesLoadsWithNoEntries(_:) with 4 test cases failed … 4 issues
✘ theWritersOwnSkeletonLoadsAndCanBeAppendedTo() … .wrongType(לעקסיקאן.yaml:2, key: "names", expected: …list)
✘ aToBWritesPlatformNamesInAvailabilityAsTheyAre() … 8 issues
✘ availabilityRoundTripsAndModeCKeepsThePlatformNames() … 5 issues
✘ storeWarningsOfAnInputWithNoMarkersAreAtTheirPlaceInTheInput() … 14 issues  (actual 19:25, 20:27, 21:45, 21:69)
✘ aWarningAfterAWordFmtRespellsIsAtItsPlaceInTheInput() … ["1:14", "2:7"] == ["1:11", "2:5"] → false
✔ theFixtureLexiconTranslatesThePlatformWordsElsewhere(), ✔ noAToBWarningNamesAPlatform()
```

**W06.9.sh in the scratch copy, with every fix except F5** (to see F5a fail on its own):

```
8 W06_11_ tests ran and passed
control: exit 0, 8 warning lines
gikh: to-english: cannot read the index store …/nostore: index store path does not exist: …/nostore
F5a (--index-store of a path that does not exist): gikh to-english exited 1 (it must warn and go on without the index)
```

**With the full prototype** (`evidence/W06/0091-prototype.diff`), in the scratch copy
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0091/proto`. The held file was copied in unchanged as
`Tests/GikhCoreTests/W06_11_SmallPoints.swift`.

```
$ swift test --skip-build --skip '\.W08_'
✔ Test run with 580 tests in 74 suites passed
$ GIKH_ROOT=$PWD bash scripts/checks/W06.9.sh             → exit 0
F5a (…): exit 0, the same files, one warning: gikh: to-english: warning: cannot read the index store …/nostore (index store path does not exist: …); going on without the index
F5b (no libIndexStore.dylib): exit 0, the same files, one warning: gikh: to-english: warning: cannot load libIndexStore (xcrun --find swift gave no toolchain with lib/libIndexStore.dylib); going on without the index
N4: the empty project dictionary loads; to-yiddish appended the store's entries to it
W06.9: all steps passed
```

**The prototype**, for reference only:
- **F5:** print the error as a `warning:` line and continue with `index = nil`.
- **N4:** `YAMLTopLevel.read(…, emptyListAllowed: true)` for the project dictionary only.
- **N2:** an early return in `AToBConverter.name` for `\PlatformVersionSyntax.platform` and `\AvailabilityArgumentSyntax.argument`.
- **Positions:** B→A pairs the non-marker tokens of the input and of the formatted text one to one, and maps each warning's position back.

The prototype passed every locked test. In particular, the W06 goldens and W02 loading are unaffected.

## 4. What a wrong implementation could still pass

- **F5:**
  - The warning wording is checked only by its prefix `gikh: to-english: warning: ` and by the substring `nostore` or `libIndexStore`.
  - An existing but empty store directory with a working library is not tested. Today it presumably loads an empty index, and each file gets `indexNotUsable`.
  - A partially readable store (`gis_load` returning 2) is not tested.
- **N4:**
  - `names: ~`, `names: null` and `names: ""` are not pinned. The prototype accepts `""` as well as an empty value. The implementer should accept only the empty plain scalar or null.
  - Whether `to-yiddish` with no additions rewrites an existing empty file is not pinned. Today it does not write at all.
- **N2:**
  - `@_originallyDefinedIn(module:, macOS 14)` and `@_specialize`/`@_spi_available` are not in the fixture.
  - A hand-written Mode B with a *Yiddish* platform name (`#פאראן(מעק־אס 27, *)`) is not covered. What B→A or B→C should do with it is undecided. I suggest a `verify` or B→C diagnostic, for a later task.
  - A fix that keeps the names but warns in a form that does not quote the platform name (for example `no lexicon word for "mac"`) would not be caught. It cannot arise with this fixture lexicon, which has every word.
- **Positions:**
  - Tested only for removed markers and for one respelled word before the warned name.
  - A wrong mapping for warnings whose own name fmt respells, or for a line whose markers are not at its start, could slip through.
  - `indexNotUsable` (always 1:1) is not affected.
  - `keywordVariants` positions are not re-tested; they are already in the input (locked by the W06_7 suites).

## 5. N1: do hexadecimal literals count as English in the W09 scan of Mode B? (recommendation)

**Rule:** the scan counts Latin letters only in `word` and `poundKeyword` tokens, the same tokens W08's
`lexicon --scan` (`UntranslatedNameScanner`) looks at. A `number` token never counts, whatever letters it holds. That covers:
- hexadecimal `0x00A1`;
- binary `0b1010` and octal `0o17`;
- exponents `1e9` and hexadecimal floats `0x1p-3`;
- digit separators `1_000`.

**Reasons:**
1. **A numeral is not a name.** "English in Mode B means symbols are missing" (CLAUDE.md), but no symbol or lexicon
   word can be added for `0x00A1`. Swift fixes the `0x`/`0b`/`0o` prefixes, the digits `A`–`F` and the exponent
   letters `e`/`p`. Mode B has no other way to write them, so counting them would make "100% Yiddish" unreachable for no gain.
2. **Rewriting is worse.** The alternative, writing the numbers in decimal, changes the author's code and makes it worse. The viewer's
   `0x00A1...0x00A7` are Unicode ranges and read best in hexadecimal.
3. **The token kind already decides it.** The Mode B lexer makes a numeric literal one `number` token: a digit, then a maximal run of
   `[0-9A-Za-z_]` (docs/mode-b-lexer.md §4.5, kind table row 14). So the rule follows the token kind, not a pattern, and agrees with W08's scanner.
4. **Not a loophole.** A token such as `1abc` is also a `number`, but it is not valid Swift (the compiler rejects it), so it cannot hide an English name in a program that builds.

**Examples:**

```
case 0x00A1...0x00A7: צוריק אמת          → nothing counted (number tokens)
לאז מאַסקע = 0b1010_1010                  → nothing counted
לאז colorHex = 0xFF                        → colorHex counted (a word); 0xFF not
```

**Related point for design-w09.** Under N2's rule, availability platform names stay in Latin script
in Mode B (`#פאראן(macOS 27, *)`). The scan should exempt them for the same reason as numbers: Swift defines them
and they have no translation. The token-kind rule above does not cover them. They are `word` tokens, so the exemption must be by position (inside an availability argument list). Recording it with N1 would keep the two together.

## 6. Choices no decision settles (for the orchestrator to record)

1. **F5 behaviour.** An unusable `--index-store` (missing store, unreadable store, or no library) gives one line
   `gikh: to-english: warning: …` before any file is converted. The line names the path or `libIndexStore`. The command then converts without the index and keeps the same exit status as without the option.
2. **N4:** a project dictionary with an empty `names:` (nothing, or only a comment, after the colon) loads
   as an empty dictionary. Lexicon tier files keep refusing an empty `entries:`.
3. **N2:** the platform names in availability arguments (`@available`, `#available`, `#unavailable`,
   `@backDeployed`) are never translated and draw no warning. The same identifiers elsewhere are names. This replaces the
   `@available` sentence of docs/a-to-b.md §4.5.
4. **Warning positions:** every field of an `ABWarning.position` (`line`, `column`, `offset`, `utf8Offset`) refers to B→A's input, not to the formatted text.
5. **N1:** as §5.
6. **Process choices:**
   - The `W06_11_` suite is held, because it fails at head, although it needs no new declaration. Activation is a copy plus `scripts/test-counts/W06-0091-small-points` = 8.
   - The check is named W06.9, after W06.8 (task 0102). The test prefix is W06_11_, after W06_10_.
   - The fixtures are under `Tests/Fixtures/W06/small-points/`.

## 7. Observations outside this task

1. **`@available` itself is translated word by word.**
   - **What happens:** with a lexicon that has `available` (the real one has `פֿאַראַן` in suggested), A→B writes
     `@פאראן(…)`. B→C keeps `@פאראן(…)` in Mode C when dictionary 5 and the fallbacks have no entry for it. I saw this with the fixture tables: Mode C held
     `@פאראן(מעק־אס 27, …)`. Swift would refuse an unknown attribute.
   - **Not checked:** whether the real dictionary 5 maps it.
   - **Suggestion:** a task to check `@available` (and other attribute names whose words are in the lexicon) through A→B→C with the real tables.
2. **Mode B names that contain a keyword's word.** `iOSApplicationExtension` would become `אי־אס־אפליקאציע־פארלענגערונג` without the N2 rule,
   so a Mode B name would hold the word of the keyword `extension`. The N2 rule avoids this here. The general case belongs to D-0051.

## 8. Files added or changed

- `Tests/Fixtures/W06/small-points/held/W06_11_SmallPoints.swift.txt` (new)
- `Tests/Fixtures/W06/small-points/lexicon/canonical.yaml` (new)
- `Tests/Fixtures/W06/small-points/lexicon/suggested.yaml` (new)
- `Tests/Fixtures/W06/small-points/lexicon/candidates.yaml` (new)
- `Tests/Fixtures/W06/small-points/mode-a/availability.swift` (new)
- `scripts/checks/W06.9.sh` (new)
- `evidence/W06/0091-tests-before-lock.sha256` (new)
- `evidence/W06/0091-prototype.diff` (new)
- `evidence/W06/0091-tests-report.md` (this file)

No spurious build failure occurred. The disk was full once ("No space left on device"), which I
reported to the lead. It was not a fault in these sources, and the build passed after space was freed.

VERDICT: DONE
