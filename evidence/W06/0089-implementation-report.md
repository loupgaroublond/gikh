# Tasks 0089 and 0090 (D-0051): implementation report

Implementer: impl-w06. Workspace: `.worktrees/t0089` (base `fa1eedb`).

Nothing under `Tests/`, `scripts/` or `Spikes/` was changed, and neither was `lexicon/`. No jj or git command that writes was run (`git status` and `git diff --stat` were only read). No GUI app was launched. Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/` (`t0089-checks/`, `apps-0089/`, `repro-0089/`).

## 1. What changed, per file

`git diff --stat`: `ABNames.swift` +80/−, `AToBConverter.swift` +42/−, `BToAConverter.swift` +19/−, `TranspileCommands.swift` +28/−, `docs/a-to-b.md` +80/−.

### `Sources/GikhCore/ABNames.swift`

- **New `ABSpelling`.** It holds the spelling table, the keyword table and a keyword-word → English map built once. It has three methods:
  - `formatted(_:)`: what keyword-aware `fmt` writes (`spellWord` with `keywordWords`). A keyword's variant stays as written (D-0051 item 4).
  - `official(_:)`: every recorded variant in official spelling (`spellWord` without the keyword exception).
  - `keyword(readingName:)`: the keyword a whole name would be read as once written in official spelling, as (English, the keyword's own word). This is item 1's test.
- **`ABWords`** (B→A's word readings, also used by A→B's dictionary-3 test) keys each lexicon word under its keyword-aware spelling and, where different, its official spelling (item 4; see §5 item 2).
- **`ABEntryIndex.init`** takes a list of respellings. Every distinct respelled entry goes into the index, the first respelling's first. The old `ABEntryIndex.formatted` (table-only) is gone.

### `Sources/GikhCore/AToBConverter.swift`

- **Item 1.** The keyword-collision test now uses `spelling.keyword(readingName:)` on the name's Yiddish (from the lexicon or a dictionary entry). The warning's `yiddish` is the keyword's own word.
- **Item 2.**
  - Once a translated name is known not to collide, it is written in official spelling (`spelling.official`). `writtenAt` keeps the lexicon spelling for dictionary-3 entries, which `LexiconCheck` checks against the lexicon.
  - The last step is `ModeBFormatter.format(_:spellings:keywords:)`. `AToBResult.keywordVariants` is fmt's report of the output itself (a second, idempotent keyword-aware format, run only when the first found a variant), so the positions are where `verify` of the output reports them, markers counted.
- **Item 6.** `additions` skips a declaration whose base token is not an identifier (operators) and one whose Yiddish base equals its English (left exactly as written). The dictionary-3 test reads the Yiddish as B→A will (`ABWords` over `spelling.formatted`).

### `Sources/GikhCore/BToAConverter.swift`

- **Item 3.** Step 1 is `format(_:spellings:keywords:)`, and `BToAResult.keywordVariants` is its report (positions in the input). The lexer then reads a kept variant as a name.
- **Item 4.** Dictionary entries are indexed under their keyword-aware and official spellings (`respellings: [spelling.formatted, spelling.official]`), and words go through `ABWords` as above.

### `Sources/gikh/TranspileCommands.swift`

- `to-yiddish`:
  - Mode B input: keyword-aware `format`, the same text `gikh fmt` writes, with its variant lines printed under the input path.
  - Mode A input: prints `AToBResult.keywordVariants` under the output path (`<dir>/<relative>/<stem>.gikh`, or `<stdout>`).
- `to-english` prints `BToAResult.keywordVariants` under the input path, before the `ABWarning` lines.
- The line format is `gikh fmt`'s: `<file>:<line>:<column>: warning: <message>`.

### `docs/a-to-b.md`

- §4.2 step 4: the collision test on the written form, with the keyword's own word in the warning.
- New step 5: the written form (official spelling).
- §4.6: the keyword-aware formatter and `keywordVariants`.
- §5.2: no entry for operators or names left as written, and the test as B→A reads.
- §6.1 step 1: keyword-aware B→A; how a variant is read; the two lookup spellings.
- New §7.3: keyword variants and their line format (the summary lines move to §7.4).
- §8.2 and §8.3: which file and path the lines are printed with.
- §11 item 10: D-0051 in one paragraph, and the change to item 1.

## 2. Tests

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warning.
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors`: exit 0. The last lines:

```
✔ Suite W04_9_ModifierDetails passed after 3.545 seconds.
✔ Test run with 425 tests in 45 suites passed after 3.546 seconds.
```

  Exactly 425: 396 earlier, plus `W06_7_KeywordVariants` (18), `W06_7_KeywordVariantsResults` (5) and `W06_8_Operators` (6), all passing.

## 3. Check scripts

All were run with `NO_COLOR=1 GIKH_ROOT=<t0089> bash scripts/checks/<n>.sh`, on the final code. Logs are in `tmp/t0089-checks/`.

| Script | Exit | Result line |
|---|---|---|
| W06.7 | 0 | `A↔B never turns a name into a keyword through a spelling change, and asks no entry for operators or names left as written` (first real run; every step passed, and `29 W06_7_/W06_8_ tests ran and passed`) |
| W06.1 | 0 | `A→B goldens (W06_1_) and the smaller parts (W06_0_) pass` |
| W06.2 | 0 | `A→B→A byte-exact for names syntax senses missing (gikh to-yiddish, gikh verify, gikh to-english, cmp)` |
| W06.3 | 0 | `W06.3 passed: the index resolves load(from:) and load(of:) at every use` |
| W06.4 | 0 | `W06.4 passed: output produced and every ambiguous spot warned with file:line and both candidates` |
| W06.5 | 0 | `W06.5 passed: the three missing words stay English and are reported` |
| W06.6 | 0 | `compiled lexicon is current (4677 lines)` |
| W05.1 | 0 | `81 files: the second run changed none; the first run changed all 20 fmt inputs` |
| W05.2 | 0 | `gikh fmt - reproduced the .expected bytes of 19 fixtures (letters replaced by U+05D0 on both sides)` |
| W05.3 | 0 | `all four W04 build fixtures round-trip byte for byte through the real tool` |
| W05.4 | 0 | `gikh verify named all four problems, a real non-official spelling, passed on fmt output and rejected both usage errors with 64` |
| W05.5 | 0 | `prepared text: 12 U+05F4 and 12 U+0022 in order, output is the input plus markers only` |
| W05.6 | 0 | `the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged` |
| W05.8 | 0 | `compiled spelling table is current (946 lines)` |
| W05.9 | 0 | `a variant of init's word stays a name through gikh fmt, is reported by fmt and verify, and is accepted in backticks` |
| W04.1 | 0 | `6 goldens type-check against the prelude modules` |
| W04.2 | 0 | `negative control: problems.yaml was refused with exit 1` |
| W04.3 | 0 | `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines` |
| W04.4 | 0 | `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind` |
| W04.5 | 0 | `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13` |
| W04.6 | 0 | `all five fixture builds behaved as required and left every file outside .build/ unchanged` |
| W04.7 | 0 | `gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; …` |
| W04.8 | 0 | `12 W04_7_ tests ran and passed` |
| W04.9 | 0 | `19 W04_9_ tests ran and passed` |

**W06.2 needed a step the tests do not cover.** With the first version of the fix (keyword-aware formatting only), `gikh verify proj/b` failed with 3 problems: `"אפן" is a spelling variant of the keyword "אָפֿן" (open)` inside the compound name `איז־אפן` (the P6 entry for `isOpen`). The compiled table records `אפן` as a variant of `open`'s word, and keyword-aware `fmt` keeps a keyword's variant even inside a compound, where it cannot become a keyword (the test report's question 7). The fix: write a translated name in official spelling once the whole name is known not to collide (§1, item 2), and look words and entries up in both spellings. With that, W06.2 and everything else pass.

After all runs:
- `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d` is empty;
- `python3 -I scripts/testlock.py verify --tree-only` gives `lock: 395 locked file(s) verified`;
- `git status --porcelain` lists only the four source files, `docs/a-to-b.md` and this report.

## 4. The five apps, rerun with the new binary

Script: `tmp/apps-0089/run-apps.sh` (the W06 report's `run-apps.sh` with a new output directory and the new binary). Real compiled lexicon and tables.

| App | Files | Byte-exact back | to-yiddish warnings | to-english warnings | `gikh verify b` | Mode C `swiftc -parse` |
|---|---|---|---|---|---|---|
| cli | 7 | 7/7 | 0 | 0 | no problems | 0 errors |
| swiftui | 8 | 8/8 | 0 | 0 | no problems | 0 errors |
| charts | 8 | 8/8 | 3 | 0 | no problems | 0 errors |
| swiftdata | 10 | 10/10 | 1 | 0 | no problems | 0 errors |
| viewer | 9 | 9/9 | 6 | 0 | no problems | 0 errors |

- **42/42 byte-exact**, `verify` clean everywhere.
- **No keyword-variant warning and no `keywordCollision` appears** (`grep -c keyword` over every `to-yiddish` and `to-english` standard error: 0). The 10 `to-yiddish` warnings are the same `set`/`Set` sense warnings as in the W06 report.
- The generated Mode B of all five apps is byte-identical to the W06 delivery (`diff -r` against `tmp/w06-impl/apps-final/*/b`).
- The `private(set)` parse errors of the W06 report are gone (task 0075 is in the base).

## 5. The reviewer's reproductions (review §6 F1, F2), with the new binary

Script: `tmp/repro-0089/run.sh`; real compiled tables.

- **F1.1 `to-english h.gikh`** (`פֿונקציע שאפן() {}` / `שאפן()`): writes `func שאפן() {}` / `שאפן()`, exit 0. It prints the verify-style lines `h.gikh:1:10` and `h.gikh:2:1: warning: "שאפן" is a spelling variant of the keyword "שאַפֿן" (init); …`, plus `no English for "שאפן"` at 1:12 and 2:3 (see §6 item 1 on these positions).
- **F1.2 `to-yiddish h.gikh -o ty`:** exit 0. The output is byte-equal to `gikh fmt` of the same file (`פֿונקציע שאפן() {}`, not the keyword), with the same two warning lines as `gikh fmt`.
- **F1.3 A→B with a `--lexicon` of unpointed variants** (`create`/`wrong`/`nothing`): exit 0, with the five `keywordCollision` lines (1:6, 5:5, 5:13, 6:5, 6:15), each naming the keyword's own word (`שאַפֿן`, `פֿאַלש`, `גאָרנישט`). The names stay English. `gikh verify`: no problems. `to-english`: byte-exact. The Mode C parses.
- **F2 `p4`** (`Equatable`, `static func ==`): `to-yiddish` exits 0 with no "needs a project dictionary entry"; the round trip is byte-exact.
- **F2 `p2`** (`let café = 1`): `to-yiddish` exits 0 with the one `untranslatedWord` warning, both without and with `--project` (no dictionary written). The round trip is byte-exact; B→A warns `no English for "café"`, as the tests expect.

## 6. Choices D-0051 and the tests did not settle

1. **Translated names are written in official spelling, also inside compounds.** The alternative is to leave a compound's keyword variant as keyword-aware `fmt` does; `verify` then fails (W06.2, the real `open`/`אפן` case above). A compound cannot be read as a keyword, so the official spelling is safe, and it is what `fmt` without the keyword exception, and `verify`, expect. This answers the test report's question 7 for A→B. It is my choice; the orchestrator may want it in `QUESTIONS.md` E8 / D-0051.
2. **Lookups in two spellings.** Lexicon words and dictionary entries are found under their keyword-aware spelling (a whole name: `שאפן` stays `שאפן` and reads `create`; item 4) and under their official spelling (the same word inside a compound written by A→B). A whole name spelled exactly as a keyword's word never reaches a lookup: the lexer has made it the keyword, or it is backticked or contextual and handled by its keyword spelling. So the second key cannot fold a name onto a keyword. Where a word has both a keyword reading and a name reading, D-0052 item 2 already prefers the name reading.
3. **A→B's `keywordVariants` positions** are computed by formatting the output a second time (idempotent, and only when the first pass found a variant), rather than by mapping positions. This is exactly the declared meaning: `== format(text, …).keywordVariants`.
4. **Which file the CLI prints A→B variants with:**
   - the output path as the user wrote it (`<dir>/<relative>/<stem>.gikh`), because the positions are in the output;
   - with standard output, `<stdout>`;
   - for Mode B input and `to-english`, the input path.
5. **`keywordCollision` for an exact keyword word** (`none` → `גאָרנישט`) and for a variant use one rule: the name's official spelling equals a keyword's word.

## 7. Anything wrong in a test or the script

Nothing found: the 29 tests, their fixtures and `W06.7.sh` passed as written on the first real run, and none was edited.

Notes:
1. **B→A's `ABWarning` positions are in the formatted text, but `keywordVariants` positions are in the input** (as the held tests require). For a file already in fmt form they coincide. For an unformatted input (the reviewer's `h.gikh`, which has no markers) they differ: the variant lines say 1:10 and the `untranslatedYiddish` lines 1:12. This predates D-0051 (B→A has always reported after its own `fmt`). Mapping the warnings back to the input would need fmt's token correspondence. It is a candidate follow-up; no test covers either way.
2. The test report's question 7 (a keyword's variant inside a compound) is answered for A→B by §6 item 1. For a human-written Mode B file, keyword-aware `fmt` and `verify` keep and report such a variant, unchanged (D-0045).

VERDICT: DONE — 425 tests pass
