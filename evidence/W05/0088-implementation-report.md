# Tasks 0088/0086, phase 2: the `#` keyword fix (D-0049), implementation report

Workspace: `.worktrees/t0085`, on head `c0cd2ac`. I ran no jj or git command that writes. Nothing under `Tests/`, `scripts/` or `Spikes/` changed, and `lexicon/` was not touched.

## What changed, per file

- **`Sources/GikhCore/ModeBFormatter.swift`**
  - New `static func hashKeywordVariant(_ name:after pound:spellings:keywordWords:) -> KeywordVariant?`. It applies when:
    - the token before the word is the punctuation `#`, directly adjacent;
    - the name is not backticked;
    - `#` + `spellWord(name)` (every variant rewritten, normalized, no keyword exception) is a key of the keyword map, which only `#` rows can match since only they start with `#`;
    - `#` + the name as written differs from it.

    It then returns one `KeywordVariant`:
    - `variant` = `#` + the name as written;
    - `official` = the row's Yiddish with `#`;
    - `keyword` = the row's English with `#`;
    - `position` = the `#` token's start;
    - `message` = the D-0045 template.
  - In `spell(_:spellings:keywords:)`, only with a keyword table, each word token is first checked with `hashKeywordVariant` against the raw token before it. If it applies, the whole token is copied as written: no change entries and no normalization (test-report decision 3: "the name as written"). It is listed, and spelling moves on to the next token. Otherwise the token is spelled word by word with D-0045's rule, as before.
  - The table-only overload passes no table, so it is unchanged.
- **`Sources/GikhCore/Verify.swift`**: no change in this phase. `verify` already takes `spell(..., keywords:)`'s `keywordVariants` and reports each as `.spellingVariant(variant:official:)` with `keyword` set, at the input position. So the `#` case is reported at the `#`, with the same message as fmt's warning.
- **`Sources/gikh/FormatCommands.swift`**: no change. `gikh fmt` already prints every `keywordVariants` entry as `<path>:<line>:<col>: warning: <message>`.
- **`Sources/GikhCore/AToBConverter.swift`** and **`Sources/GikhCore/ABNames.swift`**: see "A↔B" below.
  - The new `static func followsPound(_:)` reports whether a token is directly after a `#` token with no trivia.
  - In `name(_:range:)`, after the existing D-0051 item 1 collision check, a second check runs for a name written directly after `#`. If `#` + the translated name in official spelling is a `#` row's Yiddish text (new `ABSpelling.keyword(readingName:afterPound: true)`), A→B adds the existing `keywordCollision` warning (yiddish and keyword with `#`) and keeps the name English, exactly like item 1.
- **`docs/fmt-and-verify.md`**
  - §3.2 replaces the "not covered" note of task 0085 with the D-0049 rule, the order of the two rules, and the A→B side.
  - §6.1 item 3 gains the `#` problem (at the `#`).
  - §10 notes that the `#` names are among the warnings.
  - §6.2's keyword-variant row already covers it, with `<o>`/`<k>` including the `#`.

## Rule order

The `#` rule comes first and works on the whole word token directly after `#`. Only if it does not apply is the token spelled word by word with D-0045's rule. So:
- a name after `#` that is a variant of a non-`#` keyword's word (for example `#שאפן`) is still left as written and listed by D-0045, at the word;
- a name that would become a `#` keyword's text is listed once, at the `#`, and none of its words is touched or listed separately.

The two rules cannot both apply to one token: when the `#` rule applies, the token is skipped.

## A↔B (W06, D-0051/D-0053)

- **Through fmt, covered automatically.**
  - A→B's step 6 runs the keyword-aware `ModeBFormatter.format` on its output, as does B→A's step 1. Both now get the `#` rule.
  - B→A of `#פאראן` therefore no longer formats it to `#פֿאַראַן`. Before the fix, the lexer would have read that as `#available` and B→A would have written the keyword.
  - B→A cannot fold the variant itself: `ABWords` keys readings by the lexicon's own spellings (`formatted`/`official` of `entry.yiddish`), never by a variant. So `פאראן` has no reading, is reported untranslated and stays as written. It is the same macro name the build compiles.
- **A→B writing a name after `#`: covered by new code.**
  - A Mode A macro use `#foo` (a name that is not itself a `#` keyword) is translated by `name()` and written in official spelling (`spelling.official`, D-0051 item 2).
  - If the lexicon gives `foo` Yiddish words whose official spelling forms a `#` keyword's text (for example a macro named with a word that translates to `פֿאַראַן`), the output would be `#פֿאַראַן`, which the Mode B lexer reads as `#available`. That changes the meaning through translation plus spelling.
  - D-0051 item 1's check compares only non-`#` rows, because `#` rows start with `#`, so it missed this case.
  - The new check above makes it a `keywordCollision`, and the name stays English. Nothing in the W06 fixtures triggers it: all W06 tests and scripts pass unchanged.
- **Not changed, not a spelling question.** B→A reading a Yiddish macro name whose English reading is a `#` keyword's word (a lexicon entry `X` ↔ `available` with `X` not `#available`'s word) would give `#available` in Mode A. That is a translation collision, independent of spelling, and outside D-0049. I am mentioning it for completeness.

## Results

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warnings or errors.
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` (exit 0): `✔ Test run with 443 tests in 47 suites passed after 4.173 seconds.` That is 443 tests, all passing, including the 18 `W05_10_` and the `W06_7_`/`W06_8_` tests.
- `NO_COLOR=1 bash scripts/checks/W05.10.sh`: exit 0. This was the first run of its pass path. Last lines: `18 W05_10_ tests ran and passed` and `every keyword row round-trips through the real tool, gikh fmt makes no keyword text out of any spelling variant, and the W05_10_ suites pass`.
- Regression scripts (`NO_COLOR=1`, one after another), last line of each:
  - W05.1 exit 0: `81 files: the second run changed none; the first run changed all 20 fmt inputs`
  - W05.2 exit 0: `gikh fmt - reproduced the .expected bytes of 19 fixtures (letters replaced by U+05D0 on both sides)`
  - W05.3 exit 0: `all four W04 build fixtures round-trip byte for byte through the real tool`
  - W05.4 exit 0: `gikh verify named all four problems, a real non-official spelling, passed on fmt output and rejected both usage errors with 64`
  - W05.5 exit 0: `prepared text: 12 U+05F4 and 12 U+0022 in order, output is the input plus markers only`
  - W05.6 exit 0: `the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged`
  - W05.8 exit 0: `compiled spelling table is current (946 lines)`
  - W05.9 exit 0: `a variant of init's word stays a name through gikh fmt, is reported by fmt and verify, and is accepted in backticks`
  - W06.1 exit 0: `A→B goldens (W06_1_) and the smaller parts (W06_0_) pass`
  - W06.2 exit 0: `A→B→A byte-exact for names syntax senses missing (gikh to-yiddish, gikh verify, gikh to-english, cmp)`
  - W06.5 exit 0: `W06.5 passed: the three missing words stay English and are reported`
  - W06.6 exit 0: `compiled lexicon is current (4677 lines)`
  - W06.7 exit 0: `A↔B never turns a name into a keyword through a spelling change, and asks no entry for operators or names left as written`
  - W04.1 exit 0: `6 goldens type-check against the prelude modules`
  - W04.2 exit 0: `negative control: problems.yaml was refused with exit 1`
  - W04.3 exit 0: `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines`
  - W04.4 exit 0: `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind`
  - W04.5 exit 0: `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13`
  - W04.6 exit 0: `all five fixture builds behaved as required and left every file outside .build/ unchanged`
  - W04.7 exit 0: `gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; gikh compile added only out/hello to the working directory and TMPDIR is empty`
  - W04.8 exit 0: `12 W04_7_ tests ran and passed`
  - W04.9 exit 0: `19 W04_9_ tests ran and passed`
  - W06.3 exit 0: `W06.3 passed: the index resolves load(from:) and load(of:) at every use` (run because I changed A↔B code)
  - W06.4 exit 0: `W06.4 passed: output produced and every ambiguous spot warned with file:line and both candidates`
- `python3 -I scripts/testlock.py verify --tree-only`: `lock: 405 locked file(s) verified`.
- `find Tests scripts Spikes \( -name .build -o -name .swiftpm \) -type d`: empty.
- `git status --porcelain`: only the three `Sources/GikhCore` files, `docs/fmt-and-verify.md` and this report.
- **W05.4's filter.** Its variant row is the first whose official word is no keyword row's Yiddish word. The script writes that variant as a `let` name (`לאז <v> = 1`), never after `#`, so the `#` rule cannot apply. Even if the chosen row is one of the eight `#`-name rows (for example `פאראן`), it is an ordinary variant there. The filter does not need widening for `#` rows, and W05.4 passes.

## Fixed-point checks

The current `gikh fmt` was run on copies and compared with `cmp`:
- the six spike `.gikh` files under `Spikes/`;
- the 42 Mode B files of the five W06 apps in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/apps-0089/{charts,cli,swiftdata,swiftui,viewer}`.

All 48 have fmt exit 0, are byte-identical and produce no warning.

## Choices not settled by D-0049 and the tests

1. **Rule order:** the `#` rule first, on the whole token; D-0045 only when it does not apply.
2. **"Left as written" includes normalization.** A presentation form or unsorted marks in such a name are not fixed and not reported as `presentationForm`/`markOrder`. The whole name is the reported problem, and the programmer rewrites it. This follows the test report's decision 3. The only test name with these properties has no presentation form, so the tests do not decide it.
3. **"Directly after `#`"** means the previous raw token, markers included, is the punctuation `#`. A marker between `#` and the name breaks the adjacency. B→C's lexer only reads `#`+word as a keyword when they are adjacent.
4. **A→B:** the `#` collision check described above, reusing the `keywordCollision` warning and its message (yiddish and keyword with `#`).

## Anything wrong in a test or the script

- Nothing found. W05.10.sh ran its pass path for the first time and passed without changes.

VERDICT: DONE — 443 tests pass
