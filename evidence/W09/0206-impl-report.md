# Task 0206, implementation: the changes the review of part 2 requires

Lane t0206-impl, 2026-12-15, in the jj workspace `.worktrees/rev-0189`, on parent `kxloktuqywxn`
(the held tests of task 0206 and their evidence) plus `ulqvruyxuqpq` (the tests lane's one-line
correction of a held file, section 4). Decision: D-0158. Tests: the 34 held tests of
`evidence/W09/0206-tests-report.md`, activated byte for byte. Swift 6.4.4. All commands were run
from the workspace root.

## 1. Result

| Run | Result |
|---|---|
| `swift build` | `Build complete!` |
| `swift test` | 1199 tests in 172 suites: 1178 pass, 21 fail, 76 issues. All 21 are in the seven `T0157_*` and `T0158_*` suites |
| `swift test --skip-build --filter '\.T0206_'` | `Test run with 34 tests in 5 suites passed` |
| `swift test --skip-build --filter '\.T0189_'` | `Test run with 39 tests in 5 suites passed` |
| `swift test --skip-build --filter 'T015[78]_'` | 33 tests in 7 suites, 21 fail, the same 76 issues |
| `swift test --skip-build --skip 'T015[78]_'` | `Test run with 1166 tests in 165 suites passed` |
| The six held files against `Tests/GikhCoreTests/` | `cmp`: identical, all six |
| `gikh verify Examples` | `verified 47 files: no problems` (exit 0) |
| `gikh lexicon --check lexicon` | `1043 entries, 1100 candidates, no conflicts` (exit 0) |
| Each app's `.gikh` to English against the main checkout's `.mode-a/` | identical: cli 7, swiftui 8, charts 8, swiftdata 10, viewer 9 + 1 (Harness); exit 0, no warning, `0 ambiguous places` |
| That English back to Yiddish, then `gikh fmt` | all 43 `.gikh` files identical to the committed ones; no project dictionary copy changed |
| `gikh to-hybrid Examples/<app>/Sources -o <dir>`, before and after | exit 0 for all five; the Mode C files and maps (14, 16, 16, 20, 18 files) are byte-identical to what the binary built from `kxloktuqywxn` writes (`diff -r`) |
| `gikh transpile-for-build` of each of the 47 `.gikh` files of `Examples/` | exit 0, all 47: no name of an example app is refused |
| `python3 -I scripts/testlock.py verify` | `lock: 31 problem(s)` at the time of the run: the 5 locked files part 2 changed as proposed, the 7 files of `Tests/Fixtures/T0206/` and the 6 `T0189` suites not locked, the 6 activated `T0206` files not locked and (before the commit) uncommitted, and the old line about commit `ab3683480`. Nothing else: no locked file changed by this lane |

Tail of `swift test`:

```
✘ Test run with 1199 tests in 172 suites failed after 140.186 seconds with 76 issues.
Note: Some test targets reported failures:
  - GikhCoreTests (Swift Testing)
```

No locked file was changed (section 3).

## 2. What changed

### F1, a name written like a compound entry (D-0158 item 3)

- `AToBConverter.TokenPass.name`, new step after the keyword collision: a name converted word by
  word (no dictionary entry gave it) whose Yiddish, in the spelling `fmt` writes, is read back
  through a compound lexicon entry as another English name stays English. The test is
  `ABWords.compoundReading` (the reading with the longest entry first differs from the reading
  word by word). It looks at the name alone, not at its scope and not at whether the entry's name
  is in the program, so it holds on the first run, without `--project`, and for every kind of
  name token (local, global, argument label, member, type, case, generic parameter, function).
- Reported once per place: `AToBResult.compoundCollisions` (`CompoundNameCollision`), printed by
  `to-yiddish` as
  `a/main.swift:3:9: warning: "overTake" would be written "איבער־נעמען", which holds a compound lexicon entry and reads back as "takeover"; the name stays English`.
  The exit status stays 0 and the name is counted among the names that stay English.
- It is not a new `ABWarning.Kind`: the locked `W06Support.swift` switches over that enum without
  a default, and a new case would not compile there.
- Since the name is left as written, no dictionary-3 entry is added for it, so the second run
  writes the same bytes.

### The build and the last letter (D-0158 item 1)

- `BuildForm.firstWordNotInFinalForm(_:marks:)` (new, `ModeBFormatter.swift`): the first Yiddish
  word of a `word` token that has two letters or more and ends in a bare כ מ נ פ צ, unless it is
  exactly the official spelling of an entry marked `non-final: true`; also a marked entry's word
  typed with a final letter. The marks come from a spelling table (the compiled one by default):
  the row task 0189 added for each marked entry.
- `requireBuildForm` (`transpile-for-build`, `compile`) calls it after `firstDifference`;
  `to-hybrid` calls it for every `.gikh` input before anything is written. The line:
  `<input>:<line>:<column>: error: "נעצ" is not in its official form "נעץ" (the last letter of a word takes its final form unless its lexicon entry is marked non-final); run: gikh fmt <input>`,
  at the word's first scalar, where `verify` reports it.
- `BuildForm.firstDifference` and `ModeBFormatter.format(_, spellings: .none)` are unchanged, so
  C→B and the locked `W05_6_BuildForm` tests are as they were. The build still rewrites nothing.

### `fmt` never joins two names (D-0158 item 2)

- `FormattedModeB.joinedNames` (`JoinedNames`), filled by
  `ModeBFormatter.format(_:spellings:keywords:)`. `gikh fmt` prints one error line per place,
  exits 1 and does not write the file; other files of the call are still formatted. `gikh fmt -`
  writes nothing to standard output. `to-yiddish` and `to-english` of a Mode B file do the same
  (`BToAResult.joinedNames`).
- The rule for "two names" is in section 5, choice 1: it had to be chosen.

### The removal line after `#` (review F3)

`ModeBFormatter.lexForFormatting` listed a repaired offset once per time the lexer recorded it;
the word after `#` is read twice. The offsets are now a set.

### Documents

- `gikh-design_5.md`: "and for acronyms" is dropped. D-0153 item 2 says acronyms are not joined
  into ligatures; it says nothing about final letters, so it cannot carry the phrase.
- `docs/mode-b-lexer.md` §7.2, `docs/lexicon-format.md` §9: `open` is no longer named among the
  contextual keywords that may share a word; both say that `open`, `borrowing`, `consuming` and
  `nonisolated` are reserved for the check, and why.
- `docs/fmt-and-verify.md`: §1 (build form, and a stale sentence that said `fmt` applies no final
  forms), §3.5, new §3.5a (`fmt` never joins two names, with the rule), §4.1 (one line per
  character), new §7.1 (the build and the last letter), §10.
- `docs/a-to-b.md`: §4.2 new step 4a, §8 (the `--lexicon` limit), implementation note 8.
- `docs/lexicon-format.md` §5.2: the "cost" paragraph says what A→B now does, and what is still
  not reported.

### Item 6, `--lexicon <dir>` and its spelling facts: not done

It is more than a small change. Passing the marks of the given lexicon to A→B and B→A is about
ten lines in `setup` (`TranspileCommands.swift`). But `gikh fmt`, `gikh verify`,
`transpile-for-build` and `compile` take no lexicon; `to-yiddish --lexicon` would then write a
marked word non-final, and those four would rewrite it or, since this task, refuse it. To do it
right all four need a `--lexicon` option (and the build plugin a way to pass it), `to-hybrid`'s
check must use it, and tests. Today the round trip with such a lexicon is exact and only the
mark is not honoured (review F6). `docs/a-to-b.md` §8 now says so.

## 3. Locked files changed

None. No locked test failed on these changes: the fixtures the 0189 tests report listed (names
ending in a non-final letter under W03, W04, W05, W07, W09, T0104, T0120, T0134) either hold
one-letter names, or go through `ModeBFormatter.format` and `BuildForm.firstDifference`, which
are unchanged; the new refusal is a separate function called by the three commands.

Files under `Tests/` that this lane added: the six activated copies in `Tests/GikhCoreTests/`.
The held originals, the `T0189_*` suites and every locked file are untouched by this lane.

## 4. A held test that could not pass, and its correction

`T0206_3.fmtLeavesAFileInWhichItWouldJoinTwoNames`, index 13 (a presentation-form ligature)
compared two names with `String ==`. U+FB1F is canonically equal to U+05F2 U+05B7, so the test
took the second name for the first and then excluded every place of it. I did not edit it and
reported it. The tests lane (t0206-tests) corrected the held file in this workspace
(`ulqvruyxuqpq`, commit `59122bf8`, line 94 only: `T0189.same(name, pair.first)`); its author did
not run it. I copied the corrected file again, byte for byte, and ran it: all 14 arguments pass, and the whole `T0206_*` run is green (section 1).
Before the correction that one argument was the only red T0206 test (1 issue; 13 of 14 green).

## 5. Choices no decision or test settles (for `DECISIONS.md`)

1. **What "two different names" means for `fmt`.** Two held tests pull apart:
   `T0189_5.fmtDeletesEveryOneSaysEachAndGoesOn` wants exit 0 for a file that declares
   `אב<U+200D>גד` and uses it as `אבגד`, `אב<U+2060>גד` and `אב<U+202E>גד`; `T0206_3` wants a
   refusal when `אב<U+200B>גד` and `אבגד` are both declared. The rule that satisfies both:
   two spellings that come out alike are two names when **both are declared in the file**, or
   when **both are spellings the build accepts** (they differ by a recorded variant only, so a
   program that builds today may hold both, declared anywhere). A spelling that is only used
   and that the build refuses as written is the same name typed carelessly and is put right as
   before. Names are whole tokens, file-wide; scopes are not looked at.
   The orchestrator accepted this rule tentatively. **What it does across files**, since `fmt`
   sees one file at a time (spelling A is declared in this file, spelling B in another file of
   the target, and both would be written alike):
   - *B is one the build refuses as written* (a last letter not in final form, an invisible
     character, a presentation form). The program does not build today, so no working program
     changes its meaning. But if this file also uses B, `fmt` writes that use as A's name, and
     formats the other file's declaration to the same spelling, and the program may then build
     with one name where two were typed. For an invisible character a removal line is printed;
     for a final form or a presentation form **nothing is said**. Inside one file the same case
     is refused; across files it is not seen.
   - *A and B are both spellings the build accepts* (a recorded variant and its official
     spelling) and both stand in this file: refused, wherever they are declared.
   - *Only the variant B stands in this file* and the other file declares both B and its official
     spelling as two names: the other file is refused, but **this file is rewritten without a
     word**, and its uses of B now mean the other name. This is a program that builds today and
     means something else after `gikh fmt`. It needs a lexicon that records as a variant a
     spelling the program uses as a name of its own; it was so before this task (D-0035 item 7,
     review F2) and stays so. Closing it needs `fmt` to look at every file of the call, or of the
     target, before it writes one. Not done; it is one more pass over `joinedNames` with the
     groups of all files, a small change if the decision is that the files of one call are one
     program.
2. **A keyword typed another way is not a join.** `אינ` beside `אין` is formatted as before
   (choice 3 of task 0189). Otherwise `fmt` would refuse every file that types one keyword two
   ways, which is the case it exists for.
3. **F1 looks at the name alone.** `overTake` stays English also in a program that never uses
   `takeover`; otherwise B→A would give back `takeover` (the held test "a local name alone"
   needs the round trip). A name given by a project dictionary entry is left to that entry.
4. **The build also refuses a marked entry's word typed with a final letter** (`קם` for a marked
   `קמ`): D-0158 says "not in its official form", and `verify` reports it.
5. **`to-hybrid` makes only the last-letter check**, not the whole build-form check: it did not
   check build form before, and the task names only this refusal.
6. **`to-yiddish` and `to-english` of a Mode B file refuse a join too**: they format on their way
   and would otherwise write the joined file.

## 6. "What a wrong implementation could still pass" (tests report, section 3)

"By hand" is a run of the built `gikh` in a scratch directory outside the repository, not a test.

| Item | How it is handled |
|---|---|
| F1: other kinds of names | One rule for every name token. By hand, with the fixture lexicon: a program with `struct Takeover`/`struct OverTake`, cases `takeover`/`overTake`, functions `takeover()`/`overTake()` and generic parameters `Takeover`/`OverTake`: each own name stays English with its line; A→B→A is exact; the English program and the one compiled from Mode B both print `2 1 2 1 (2, 1)`; nothing is written into the project directory |
| F1: names in two files of one module | The rule needs no second file: the own name stays English in whichever file it stands. Not run |
| F1: only `--lexicon` runs | The compiled lexicon has one compound, a keyword's. The same code runs; the five apps round-trip unchanged |
| F1: a hand-written Mode B file with both names | Not handled, and cannot be: in Mode B they are one name |
| F1: a collision through an existing project dictionary entry | Left as task 0189 made it: reported with the entry's line; what is written is the entry's Yiddish. Documented as not checked |
| F1: keeps the name and prints the line but exits 1 | Exit 0 (seen in every run above) |
| F1: the three programs of choice 2 | The own name stays English there too |
| Item 1: a marked entry and the build | **By hand:** `lexicon/` copied to a scratch directory with one more suggested entry `{yiddish: קמ, english: km, non-final: true}`; `gikh lexicon --spelling-table` of it written over `Generated/CompiledSpellingTable.swift` (one more row, `קם` → `קמ`); `swift build`. A file with the names `קמ` and `קמ־קמ`: `fmt` changes nothing, `verify` clean, `compile` exit 0 and the program prints `1 2`, `to-hybrid` and `transpile-for-build` exit 0 and write their files. The same with `קם`: `verify` reports it, and all three refuse at `1:8` with `"קם" is not in its official form "קמ"`, writing nothing. Then the generated file was put back (`jj diff --stat Sources/GikhCore/Generated`: nothing) and rebuilt |
| Item 1: before `_`, a digit, in backticks, in an interpolation | By hand, each in a file otherwise in `fmt` form: all three commands exit 1 at the word (`1:8`, `1:8`, `1:9`, `2:15`), `verify` reports the same place |
| Item 1: after `#` | Same code path (the word after `#` is a `word` token); not run |
| Item 1: a word of the real lexicon; a keyword | `צאָל` is built. `אינ` for the keyword `אין` is refused by all three at its place |
| Item 1: string text and comments | `"נעצ" // נעצ` is built; by hand |
| Item 1: the wrong line | The position is the word's own first scalar, from the lexer's token |
| Item 2: two names in different scopes | Refused (file-wide); by hand |
| Item 2: a name against a keyword's word | Not a join (choice 2): `אינ` and `אין` in two loops are formatted; by hand |
| Item 2: `gikh fmt -`, `to-yiddish` and `to-english` of a Mode B file | Refused, exit 1, nothing written; by hand |
| Item 2: a recorded variant that is no two-letter spelling | `דעמפונג` beside `דעמפֿונג`, neither declared in the file: refused (both are accepted by the build); the variant alone is rewritten; by hand |
| Item 2: mark order | Same code path (the group key is the output token); not run |
| Item 2: refuses whenever a word is rewritten / compares only declared names | Neither: see choice 1. A spelling that is only used counts when the build accepts it |
| F3: duplicate lines removed by their text | The offsets are a set of scalar offsets, not lines of text |

## 7. Not verified, open

- No app was built or run, no GUI check. No `.gikh` file of the apps changed.
- `scripts/check.sh` was not run.
- F1 with names in two files; item 1 after `#`; item 2 by mark order: not run (table above).
- `fmt` formats each file alone: two names in two files that would be written alike are not seen.
- `docs/tooling.md` and the test plans were not brought up to date.
- Item 6 is not done (section 2).

## 8. Failed or odd

- One full `swift test` run (the second of three) printed its summary line (`1199 tests`, 77
  issues, as expected before the held file was corrected) but only 1135 of the per-test result
  lines; cause unknown, as in the tests lane's note on missing lines. Other lanes were running
  tests on the machine at the time. The first and third runs printed all 1199. Not kept: the
  log held nothing but the missing lines.
- My probe program for F1 first used `box.count` on an array; with `--lexicon` the library
  dictionary is left out, so the fixture word of `count` was written for a library member and
  the Mode B program did not compile. That is the known behaviour of `--lexicon`, not this
  change; the probe without that expression runs (section 6).
- No command was refused by the permission system. Nothing went to `evidence/spurious/`.
- Run log: `evidence/W09/0206-impl-run.log`. Scratch files are in the job's own directory.
