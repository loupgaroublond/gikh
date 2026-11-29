# W05 independent review

Reviewer: reviewer for W05 (claude-opus), who did none of the work. Tree: jj workspace
`.worktrees/w05-review` at `a753727`. Scratch work: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w05-review/`.
The probe scripts used are kept there: `harness.py`, `probes1.py`, `probes2.py`, `p3.py`, `p55.py`, `p75.py`,
`kwrows.py`, `tamper.py`, `render/render.swift`, each with its `.out` log.
No tracked file was edited and no jj/git write command was run in the workspace. No GUI app was launched.

## 1. What I ran and saw

All with `NO_COLOR=1`, run in the foreground in the workspace:

| Command | Result |
|---|---|
| `swift build --build-tests -Xswiftc -warnings-as-errors` | exit 0 |
| `swift test -Xswiftc -warnings-as-errors` | exit 0, `Test run with 333 tests in 33 suites passed`; no skip, no `.disabled`, no `withKnownIssue` anywhere in `Tests/` |
| `W05.1.sh` | PASS: 81 files, the second run changed none; the first run changed all 20 fmt inputs |
| `W05.2.sh` | PASS: `gikh fmt -` reproduced the `.expected` bytes of 19 fixtures |
| `W05.3.sh` | PASS: all four W04 build fixtures round-trip byte for byte through the real tool |
| `W05.4.sh` | PASS: four problems named, a real variant, passes on fmt output, usage errors 64 |
| `W05.5.sh` | PASS: 12 U+05F4 and 12 U+0022, output is the input plus markers only |
| `W05.6.sh` | PASS: rejected by swift build, transpile-for-build and compile with the fmt message, repository unchanged |
| `W05.8.sh` | PASS: the compiled spelling table is current |
| `W01.4.sh`, `W01.5.sh`, `W01.7.sh` (with `GIKH_ROOT` set, as `check.sh` does) | all PASS |
| `W04.0`–`W04.8.sh` except `W04.4b` | all PASS |
| `python3 -I scripts/testlock.py verify` | `318 locked file(s) verified` |
| `shasum -c evidence/W05/tests-before-lock.sha256` | all 66 W05 test files and fixtures equal what the test writer delivered |
| `shasum` of `scripts/checks/W05.*.sh` | equal to `check-scripts-after-real-run.sha256`; only `W05.4.sh` differs from `check-scripts-before-implementation.sha256` |

Every W05 test file, fixture and script is in `Tests/tests.lock`. After the spike checks I removed the
`.build` folders they left under `Spikes/` (`plugin-error`, `plugin-hello`, `xcode-error`). The workspace is clean.

## 2. The central question: is anything stripped, normalized or skipped before a comparison?

I read every comparison in `W05Support.swift`, the seven `W05_*.swift` files, the seven scripts, and
`Verify.swift`, `CToB.swift`, `ModeBFormatter.swift` (`BuildForm`).

- **Swift tests.** Outputs are compared with `expectBytes`, which is `Array(a.utf8) == Array(b.utf8)` with
  nothing removed. Yiddish values are compared by scalars or by `fp` fingerprints, never with `String ==`.
  (`String ==` would matter here: it treats U+FB2E and U+05D0 U+05B7 as equal.) `insertionOnlyViolation`
  (W05.5) is an extra check next to the byte comparison and removes nothing. The decoder is strict.
  The fixtures are read raw (`String(validating:as:)`).
- **Scripts.** They compare with `cmp -s` on raw files (W05.2, W05.3), with SHA-256 snapshots (W05.1, W05.6),
  or by exact line matching (W05.4).
  - **One transformation exists.** `W05.2.sh` step 2 replaces every Hebrew letter U+05D0–U+05EA with U+05D0
    in both the input and the `.expected` file *before* formatting, so that the real spelling table cannot
    rewrite placeholder words. The output is then compared whole, with `cmp`. Markers, ״, `"`, points and
    every other scalar are untouched, and the script fails if any compiled variant is made only of U+05D0.
    This prepares test data; it strips nothing from the output. The byte-exact goldens with the fixture
    table are in the Swift suite. I accept it.
- **`verify`.**
  - The round-trip decision is `Array(back.utf8) == Array(text.utf8)` (`Verify.swift:227`).
  - `BuildForm.firstDifference` compares scalar arrays.
  - `CToB` restores the map entries with `HebrewText.sameScalars`.
  - The spelling table looks words up by exact scalars.

### Tampering, in a scratch copy of the repository (`scratch/repo`, never the workspace)

| # | Tamper | Swift tests (`--filter .W05_`) | Scripts |
|---|---|---|---|
| E1 | remove one `⟨PDI⟩` from `fmt/code.expected` | red: goldens, fixed point, B→C→B, build form, verify-passes | W05.1, .2, .3, .4 all FAIL |
| E2 | one byte (`=`→`+`) in `fmt/code.expected` | red (same five tests) | W05.2 FAIL |
| E3 | first `⟨RLI⟩`→`⟨LRI⟩` in `fmt/code.expected` | red (also the rule-line-by-line test) | W05.2, W05.4 FAIL |
| E3b | first `⟨RLI⟩`→`⟨LRI⟩` in `w04-corpus/basics.expected` (round-trip corpus only) | red: B→C→B, fixed point, build form, verify | — |
| E4 | C→B drops its first RLM | red: `bToCThenCToBGivesTheFmtOutputBackByteForByte`, `aLatinKeywordComesBackInYiddish`, both verify-passes tests (190 issues) | W05.3, W05.4 FAIL |
| E5 | C→B drops its first FSI | red: B→C→B and both verify-passes tests (96 issues) | W05.3, W05.4 FAIL |
| E6 | `verify`'s B→C→B comparison strips markers before comparing | **green** (all 46 pass) | — |
| E7 | the annotator omits the PDI after a Latin word | red (8 tests) | W05.1, .2, .3, .4, .6 FAIL |
| E8 | `transpile-for-build`/`compile` skip the build-form check | green (it is not unit-tested) | **W05.6 FAIL**: "swift build of the package with the unformatted main.gikh succeeded" |
| E9 | fmt turns a 2-scalar `״X` word into `"X` | red (9 tests, both W05.5 tests among them) | W05.5 FAIL |

E6 going unnoticed does not weaken the criteria. Step 4 of `verify` already requires every marker to be in
fmt's place before step 5 runs, and C→B always re-annotates, so a marker-only difference cannot reach step 5
unless C→B itself is broken. E4 and E5 show a broken C→B is caught by the W05.3 tests and also by `verify`'s
byte comparison as it stands. The byte comparison in step 5 is still not pinned by any test of its own (note N1).

**Conclusion: nothing is stripped, normalized or skipped before any comparison.** Each kind of tampering I
tried turns a test or a script red.

## 3. Do the checks prove what the criteria say? Circularity

The `.expected` files come from the designer's reference implementation. The goldens therefore pin the
implementation to that implementation's reading of the rule. To break the circle I did two things:
- I checked the expected files and my own probes against the design's rule by reading them, marker by marker.
- I ran `fmt`, `verify` and B→C→B through the real CLI with the real compiled tables on 55 inputs of my own
  and 115 keyword contexts (sections 4 and 5). None of them is in the corpus.

The round-trip tests are not vacuous. `theFilteredMapIsNotEmpty` proves the module and fallback restore paths
run, and `aLatinKeywordComesBackInYiddish` proves C→B does change text that is not in fmt form.

One gap: the Swift tests use only the fixture lexicon, never the compiled tables. The real tables are exercised
only by the scripts (W05.2 step 2, W05.3, W05.4) and by my probes. This is how D-0043 item 1 was missed by the
reference implementation. My section 5 now covers every row of the real table.

## 4. Probes (real CLI, real compiled tables)

Each input was written by a script with explicit code points. For each one I ran:
- `gikh fmt -` twice;
- `gikh verify` on the formatted file;
- `gikh transpile-for-build`, then `gikh to-yiddish`, comparing the bytes with the formatted file;
- `swiftc -typecheck` on the Mode C where the snippet is a valid program;
- `gikh verify` on the unformatted input.

I checked the formatted output against the rule by eye, in escaped form. Unless the table says otherwise,
every probe was idempotent and passed `verify`, its round trip was byte-exact, and its Mode C type-checked.
The probe that was not formatted gave `1:1: not formatted: the file has no bidi markers`.

### Line kinds

| Input | Expected (design §2.4) | Got |
|---|---|---|
| code lines | `⟨RLM⟩⟨RLI⟩…⟨PDI⟩` | as expected |
| blank lines, `\n` alone | `⟨RLM⟩` | as expected |
| whitespace-only lines (spaces, tab) | `⟨RLM⟩` + whitespace | as expected |
| `//` comment only, indented `// MARK:` | `⟨RLM⟩[indent]⟨RLI⟩// …`, no PDI | as expected |
| trailing `//` and `///` comment | `⟨RLI⟩code // c`, no PDI | as expected |
| block comment, one line / several lines | PDI after `*/` / middle lines untouched, `*/ ⟨RLI⟩code⟨PDI⟩` | as expected |
| `"""` string: opening, inside, closing lines; closing followed by `)` | `⟨FSI⟩"""` / unchanged / `"""⟨PDI⟩`, `"""⟨PDI⟩⟨RLI⟩)⟨PDI⟩` | as expected |
| multi-line interpolation inside `"""` | nothing inside the string | as expected |
| raw string `#"…"#`, raw multi-line `#"""` | FSI before `#`, PDI after the last `#` | as expected |
| nested interpolation with a Latin name and two inner strings | inner `⟨LRI⟩name⟨PDI⟩`, each inner string `⟨FSI⟩…⟨PDI⟩` | as expected |
| regex `#/[a-z]+/#` | `⟨LRI⟩#/[a-z]+/#⟨PDI⟩` | as expected (round trip exact; see N4 for the bare `/a+b/` form) |
| `#אויב`/`#אַנדערש`/`#ענדאויב`, `#אויב os(macOS)` | no LRI on Yiddish; `⟨LRI⟩os⟨PDI⟩(⟨LRI⟩macOS⟨PDI⟩)` | as expected |
| `@discardableResult`, `@MainActor` | `⟨LRI⟩@objc⟨PDI⟩` form | as expected |
| backticks `` `class` ``, `` `לאָז` `` | LRI only on the Latin one | as expected |
| numbers `1_000 + 0x1F + 1.5e3`, `1+2`, `0..<3` | no markers | as expected |
| `Int.max`, `(Int.max, Int.min)`, `Foo.bar(baz)`, `[1].map { $0 + 1 }` | one isolate per Latin word, `$0` none | as expected |
| key path `/״א.ב`, division `6 \ 3` | no change, round trip exact | as expected |
| CRLF; lone CR; CRLF+CR+LF mixed | PDI before the whole line end, every line RLM | as expected |
| no final newline, trailing spaces/tab, trailing whitespace without newline, `// c   ` | PDI before trailing whitespace; nothing added | as expected |
| empty file; whitespace-only file; `// x` without newline | empty; `⟨RLM⟩   `; `⟨RLM⟩⟨RLI⟩// x` | as expected; `verify` passes the empty file |
| BOM | rejected at 1:1 | `<stdin>:1:1: error: invisible character U+FEFF in code`, exit 1 |
| a marker typed inside string text / a comment | kept as text | kept; round trip exact |
| `;` on one line; operator-only line; `}` line | one isolate per line | as expected |
| Latin `in` in a closure, Latin `self`/`as`/`Any` | `verify` reports a Latin keyword (FV §5.4) | `B→C→B changes "in" to "אין"` at 1:32 (counted: correct) |

### Damage to a formatted file

I ran `verify` and `transpile-for-build` on the damaged file, then `fmt` on it. The base file was 4 lines:
a trailing comment, a struct, an indented member with a string and an interpolation, and `}`.

| Damage | `verify` (positions counted by hand, all correct) | build tools | `fmt` |
|---|---|---|---|
| first RLM removed | `1:1: bidi markers here are ⟨RLI⟩; gikh fmt writes ⟨RLM⟩⟨RLI⟩` | rejected, `1:1`, nothing written | gives the base back |
| line 2 RLI removed | `2:1: … ⟨RLM⟩; … ⟨RLM⟩⟨RLI⟩` | rejected, `2:2` | base |
| one LRI removed | `1:12: … none; … ⟨LRI⟩` | rejected | base |
| FSI removed | `3:31: … none; … ⟨FSI⟩` | rejected | base |
| last PDI removed | `4:4: … none; … ⟨PDI⟩` | rejected | base |
| RLI swapped for LRI | `1:1: … ⟨RLM⟩⟨LRI⟩; … ⟨RLM⟩⟨RLI⟩` | rejected | base |
| RLM duplicated | `3:1: … ⟨RLM⟩⟨RLM⟩; … ⟨RLM⟩` | rejected | base |
| RLM moved after the indentation | `3:1: … none; … ⟨RLM⟩` | rejected | base |
| extra RLM in mid-line | `1:11: … ⟨RLM⟩; … none` | rejected | base |
| LRI inside a name / PDI inside a keyword | `2:13: bidi marker LRI inside a token` / `2:5: … PDI …` | rejected with the lexer error | rejected, same position |
| U+FB2E in a name | `2:13: presentation-form letter U+FB2E in a name; the stored form is U+05D0 U+05B7` | rejected | decomposed |
| U+FB2E in a string / in a comment | passes | builds | untouched (correct, FV §3.1) |
| marks out of order (shin, U+05C1, U+05BC) in a name | `2:13: marks on a letter not in canonical order` | rejected (`2:14`, first differing scalar) | reordered |
| the same in a string | passes | builds | untouched |
| variant `נאמען` in a name | `2:13: non-official spelling "נאמען"; the official spelling is "נאָמען"` | **builds** (build form, D-0035 item 7) | rewritten |
| the same in a string / in a comment | passes | builds | untouched |
| fully unformatted | `1:1: not formatted: the file has no bidi markers` | rejected | base |

### W05.5: ״ and `"`

In each of these, `fmt` only inserted markers, and the counts of ״ and `"` were unchanged:
- a string followed directly by `״א`;
- `״א` followed directly by `"x"`;
- `"״"`, and `"״x״"`;
- the acronym `ור״ל`;
- `״א` inside an interpolation;
- `"` and ״ inside a block comment, a line comment, a raw string and a multi-line string.

`״א.self` after `"a",` is also unchanged, apart from `verify` reporting the Latin `self`.

### Rendering (CoreText, fixed-LTR paragraph vs first-strong paragraph; `render/render.swift`)

| Stored | Fixed-LTR | First-strong |
|---|---|---|
| `⟨RLM⟩⟨RLI⟩לאָז א = 1 // TODO: fix ב` | `ב TODO: fix // 1 = א זאל` | same |
| `⟨RLM⟩⟨RLI⟩לאָז א = ⟨LRI⟩Int⟨PDI⟩.⟨LRI⟩max⟨PDI⟩⟨PDI⟩` | `max.Int = א זאל` | same |
| `⟨RLM⟩⟨RLI⟩⟨LRI⟩@MainActor⟨PDI⟩ פֿונקציע ב() {}⟨PDI⟩` | `}{ )(ב עיצקנופ @MainActor` | same |
| `⟨RLM⟩    ⟨RLI⟩// MARK: - ב` | `    ב - :MARK //` | `ב - :MARK //    ` |
| the first line above with no markers | `א זאל = Int.max // TODO: fix ב` (scrambled) | `ב Int.max // TODO: fix = א זאל` |

Formatted lines read in the same order in both viewers, and the unformatted line does not. This confirms the
visual claim of FV §2.8.

## 5. Every row of the real keyword table through the round trip (D-0043 item 1)

`kwrows.py` places each of the 116 rows in a minimal valid context. Every other keyword in the context is
Yiddish too, and the names are Latin. It then runs fmt → verify → transpile-for-build → `swiftc -typecheck`
→ to-yiddish and compares the bytes. It also checks that the English keyword appears in the Mode C.

- **Every row round-trips byte for byte and passes `verify`,** except `#sourceLocation`, which B→C refuses by
  design (`1:3: B→C fails: #sourceLocation is not allowed in a .gikh file`). This includes all five `#` + word
  rows (`#selector`, `#keyPath`, `#colorLiteral`, `#fileLiteral`, `#imageLiteral`). So D-0043 item 1's rule is
  needed, and complete for the current table. Because of it, a Latin `#selector` is reported, which is
  consistent with FV §5.4.
- **Rows where the round trip holds but B→C leaves the word in Yiddish, so the Mode C does not compile.**
  These are a B→C defect, not a W05 one, but they matter for W05 (see section 8):
  - `safe` and `unsafe` in `unowned(safe)` and `unowned(unsafe)`: "unknown option 'זיכער' for attribute 'unowned'";
  - `nonsending` in `nonisolated(nonsending)`;
  - `set` in `private(set)` (task 0075).
- **Type-check failures that come from my snippets, not from gikh:**
  - the literal rows (no type context);
  - `#unavailable` (I wrote `*`);
  - `package` (needs `-package-name`).
- **One row I could not test:** `precedence` has no place in current Swift syntax, so it has no context.

## 6. Per criterion

- **W05.1 (fmt is idempotent): AGREE.** 75 Swift corpus texts and 81 files through the real tool, plus all 55
  of my inputs and 116 keyword contexts were idempotent. The proof sketch in FV §3.7 holds up.
- **W05.2 (markers follow the rule): AGREE.** The goldens are byte-exact, and there is an independent
  line-by-line rule checker and a "no marker in text tokens" test. My probes match the design's rule for every
  line kind. The departures where a marker cannot be placed (no PDI after `//`, nothing inside multi-line
  tokens) are recorded in D-0035 and asked as Q4. No marker ever lands inside a name, string text or a comment.
- **W05.3 (B→C→B is byte-exact, nothing stripped): AGREE.** Raw bytes are compared on both sides, the comparison
  goes red when C→B is tampered with (E4, E5), and the round trip holds on all my probes and on every keyword
  row. Caveat: C→B re-runs the annotator, so the round trip proves that B→C keeps every non-marker token and
  that the markers are fmt's. It does not prove that B→C carries markers, which by design it drops.
- **W05.4 (`verify` fails on each problem and names it): AGREE.**
  - Every kind of problem is named with the exact message, at a position I counted by hand and found correct.
  - It passes on fmt output.
  - The change to `W05.4.sh` (found in history at `fbb1b31` → `3254e11`) is legitimate. Under the real
    table, `#selector` in Latin is a keyword typed in Latin, which FV §5.4 says `verify` must report. The
    exclusion covers exactly that one file, which is still verified in the Swift suite with the fixture table.
  - The added assertion is sound and strict: exactly one problem, on line 5, `selector` → a Yiddish word, and
    the summary line.
- **W05.5 (״ and `"` never swapped): AGREE.** The fixture checks are byte-exact plus counts plus insertion-only,
  the E9 tamper turns them red, and my ten extra mixtures came out the same way.
- **W05.6 (the build rejects an unformatted file): AGREE.**
  - The message is exactly `<path>:<l>:<c>: error: this file is not in gikh fmt form; run: gikh fmt <path>`,
    the design's wording, for `swift build` through the plugin, `transpile-for-build` and `compile`.
  - Nothing is written: no `.swift`, `.gikhmap` or executable, and the repository is unchanged. The script
    asserts this and my probes confirm it: the output directory is never created.
  - Files that pass are really compiled: W01.4/5/7 and W04.4/5/6/7 build and run formatted files, and E8 shows
    the check is effective.
  - Build form versus fmt form (a file with a non-official spelling builds) is sound, and section 7 F1 adds a
    second reason. It departs from the design doc's letter ("rejects unformatted files"); it is recorded in
    D-0035 item 7 and asked as Q2.
- **W05.7 (screenshots for the user):** FV §11 says clearly what to capture: the file, the two viewers, the
  expected appearance and the file names, with a CoreText text record to compare against. It is queued for
  the GUI hold.

## 7. Findings

### Blocking

None.

### Should-fix

**F1 — `fmt`'s spelling step can turn a name into a keyword and break or change a program.** Of the compiled
spelling rows, 70 have a keyword's Yiddish as their official spelling. Some of these variants are ordinary words:
- `שאפן` → `שאַפֿן` (`init`)
- `פאלש` → `false`
- `גארנישט` → `nil`
- `עפעס` → `some`
- `קיינס` → `none`
- `אבי` → `any`
- `אלס` → `as`
- `סופער` → `super`
- `קאפירן` → `copy`

A name spelled like one of them is rewritten into the keyword. Reproducer: `probes2.py`, `name-is-init-variant`.
1. Input: `פֿונקציע שאפן() -> Int { צוריק 1 }` and `לאָז א = שאפן()`.
2. In build form (variant kept) it builds and type-checks.
3. After `gikh fmt`, `verify` passes, but the Mode C is `func init() -> Int` and fails with "keyword 'init'
   cannot be used as an identifier here".

Where the declaration is outside the formatted file, a `פאלש`/`גארנישט` reference could silently become
`false`/`nil` and still compile. This does not break W05.1–W05.6 as written; it breaks "formatting never changes
meaning".
- Suggested rule: the spelling step must not rewrite a word into a keyword's spelling unless the word was
  already in a keyword position. Or keyword variants could be left out of the spelling table, or the user
  could be asked.

**F2 — task 0075 needs C→B work too, and its scope is wider than `private(set)`.** Reproducer: `p75.py`.
1. I simulated the fix: wrote the English word into the Mode C that B→C produced.
2. `private(set)`, `unowned(safe)`, `unowned(unsafe)` and `nonisolated(nonsending)` then all type-check.
3. But `gikh to-yiddish` gives back `(⟨LRI⟩set⟨PDI⟩)` etc. in Latin, so B→C→B fails and `verify` will report
   the file.

The cause is that swift-syntax tokenizes the modifier detail as an identifier, and `CToB.isKeywordToken` ignores
identifiers. The task's plan ("records it as a `keyword` entry … and C→B writes it back") conflicts with the
locked W05.3 test `bToCThenCToBGivesTheFmtOutputBackByteForByte` item 3, which requires C→B to give the same bytes
from a map holding only `module` and `fallback` entries.
- Recommended approach: C→B restores a `DeclModifierDetailSyntax.detail` (and the `unowned(...)` detail) whose
  text is a row's English, by syntax rather than through the map. That needs no lock change.
- 0075's scope should name all four forms, plus `internal(set)`, `fileprivate(set)`, `public(set)`,
  `package(set)` and `open(set)`.

### Notes

- **N1.** `verify`'s byte comparison in step 5 is not pinned by any test of its own. E6 (stripping markers there)
  stays green. It is unreachable while C→B re-annotates, and the W05.3 tests guard C→B, so this is harmless.
  A one-line test that feeds `verify` a C→B that changes markers would pin it.
- **N2.** The Swift tests never use the compiled tables. Real-table coverage is in the scripts only, plus this
  review's keyword sweep. Worth a check that round-trips every keyword row (my `kwrows.py` as a model).
- **N3.** An inner string in an interpolation whose text is Yiddish renders with its own direction inside an
  LTR outer string (`")ב(/"`, read right to left). This is what FSI does, and it is correct, but it is
  surprising. It should appear in the W05.7 showcase so the user sees it.
- **N4.** (W03, not W05.) A bare-slash regex written `/a+b/` in Mode B is read as flipped slashes and becomes
  `\a+b\` in Mode C, which does not compile. The round trip is exact. How bare regexes are written in Mode B
  looks undecided ("regexes parked for later").
- **N5.** The `precedence` keyword row has no context in current Swift and could not be tested.
- **N6.** `W05.4.sh` had an intermediate version in history (`2dceddb`, `2b44e2ca…`). The final version equals
  the recorded after-real-run hash; nothing in the intermediate survives.

## 8. Follow-up tasks I recommend

1. **(F1)** Stop `fmt` turning names into keywords through spelling variants, or put the question to the user.
   Include a locked test with a name spelled `שאפן`.
2. **(F2)** Widen task 0075:
   - all declaration-modifier and `unowned(...)` details;
   - a C→B rule by syntax (no lock change);
   - new goldens that compile and round-trip.
3. **(N1, N2)** Add a test pinning `verify`'s byte comparison, and a real-table round trip of every keyword row
   to the checks.

VERDICT: AGREE WITH FINDINGS — W05.1–W05.6 met; should-fix: fmt can rewrite a name into a keyword (F1), and task 0075 needs C→B changes and wider scope (F2)
