# W06 independent review

Reviewer: reviewer-w06 (claude-opus). I did none of the W06 work. Workspace `.worktrees/w06-review`
at `2935b58e`. Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06-review/` (called `$S` below;
every probe, log and copy is there). No jj or git command that writes was run. No tracked file
other than this one was edited. No GUI, no screenshot, no `check.sh`, no `W01.6`/`W01.8`/`W04.4b`.
No `.build`/`.swiftpm` is left under `Tests/`, `scripts/` or `Spikes/`.

## 1. What I ran and what I saw

| What | Result |
|---|---|
| `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors` | `Build complete!`, 0 warnings |
| `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` | `Test run with 396 tests in 42 suites passed`, exit 0 |
| Skips, `.disabled`, `withKnownIssue`, `XCTSkip`, `.enabled(if:)` under `Tests/` | none |
| `shasum -a 256 -c evidence/W06/tests-before-lock.sha256` | 26/26 OK |
| `shasum -a 256 -c evidence/W06/check-scripts-before-implementation.sha256` | W06.1, .2, .6 OK; W06.3, .4, .5 differ (the D-0047 change, §3) |
| `python3 -I scripts/testlock.py verify` | `lock: 371 locked file(s) verified` |
| `scripts/test-counts/W06` | 27 |
| `bash scripts/checks/W06.1.sh` | exit 0 (8 s): `A→B goldens (W06_1_) and the smaller parts (W06_0_) pass` |
| `bash scripts/checks/W06.2.sh` | exit 0 (8 s): `A→B→A byte-exact for names syntax senses missing (gikh to-yiddish, gikh verify, gikh to-english, cmp)` |
| `bash scripts/checks/W06.3.sh` | exit 0 (48 s): `W06.3 passed: the index resolves load(from:) and load(of:) at every use` (a real SwiftPM package with GikhPlugin, store of 348 units; the control without the index gives 4 warnings and a different output) |
| `bash scripts/checks/W06.4.sh` | exit 0 (39 s): `W06.4 passed: output produced and every ambiguous spot warned with file:line and both candidates` |
| `bash scripts/checks/W06.5.sh` | exit 0 (9 s): `W06.5 passed: the three missing words stay English and are reported` |
| `bash scripts/checks/W06.6.sh` | exit 0 (5 s): `compiled lexicon is current (4677 lines)` |
| Five apps, my own script (`$S/apps/run.sh`), real tool, real tables | 42/42 files byte-exact back, `verify` 0 problems in all 42, `swiftc -parse` of the `to-hybrid` Mode C: **0 errors** in all five apps, 10 names stay English (§5) |
| Tamper experiments in a scratch copy (`$S/tamper/tree`) | 7 of 8 caught by the locked tests; the 8th caught only by the CLI scripts (§4) |

The W06.3/W06.4 package builds took under a minute here, not 10–15 minutes: the store package's
build reported `Build complete! (28.35 sec)` with swift-syntax compiled (the log shows the
`SwiftSyntax` and `GikhCore` steps). It really built and indexed.

**Order.** Tests `4a69d41` → lock `47a150c` → checks `4939543` → lock `115a2ed` → implementation
`2935b58`. The implementation commit touches nothing under `Tests/` or `scripts/`. The commit
timestamps are all within one minute (the merge was replayed), so the order proves only the merge
order; the hash list `tests-before-lock.sha256` is the real proof that the 26 test files are what
the test writer delivered, and they are byte-identical.

## 2. Per exit check

| Check | Established? | Evidence |
|---|---|---|
| **W06.1** A→B matches the locked goldens; maqaf, ״, final forms, fmt form | **Yes**, with the fixture's own tables | `W06_1_Golden` (byte-exact goldens, `modeBIsInFmtForm`) and `W06_0_Parts`; tamper T1 (one letter of `names.gikh.expected`) and T6 (no fmt step) go red. My probes with the real tables: `name2` → `נאָמען2`, `name_value` → `נאָמען_ווערט`, `nameURL` → `נאָמען־ור״ל` (final ן before a digit, `_` and maqaf), `Counter`-style types get ״ when the word exists. The fmt form under the *real* spelling table is shown by W06.2's `gikh verify`, not by W06.1 (the Swift tests use an empty spelling table). |
| **W06.2** A→B→A byte-exact on the corpus | **Yes** | `W06_2_RoundTrip` and the CLI script (to-yiddish with the real compiled tables and the fixture lexicon, `verify`, to-english, `cmp`). Reproduced on the five apps (§5). Caveat: see F4 on what "exact" rests on. |
| **W06.3** With a project that builds, the shared word resolves through the index | **Yes** | `W06_3_Index` (`swiftc -index-file`, both USRs, 4 calls with the right USR, B→A exact with no warning) and W06.3.sh (real SwiftPM + plugin store, positive and control). My own store (`$S/idx`, `swiftc -index-file`, CLI end to end): with the store, exact and no warning; with no store, 4 warnings and `from` at every spot; a file with one added line (stale), and the same text under another path, each give `indexNotUsable` at 1:1 plus the 4 warnings; tamper T3 (index ignored) goes red. |
| **W06.4** A project that doesn't build still converts; every ambiguous spot warned with `file:line` and candidates | **Yes** | `W06_4_BestEffort`, W06.4.sh (`swift build` fails at `main.gikh:22`, to-english exits 0, output equals `broken/main.swift.expected`, exactly 4 warnings at 19, 20, 21, 21 naming both candidates); tamper T7 (no warning on the first-candidate path) goes red. A Mode B syntax error (`פֿונקציע ( {`) still converts; a *lexer* error (unterminated string) stops B→A with an error, as AB §6.1 says. |
| **W06.5** Missing English words stay English and are reported | **Yes** | `W06_5_Missing`, W06.5.sh (five warnings, no keyword line, summary `untranslated words: widget, frobnicate, http`); tamper T4 goes red. Probes: `snake_case_name` → `snake_פֿאַל_נאָמען`, `parseHTTPRequest` → `צעגלידערן־HTTP־בקשה`, each with a warning and the summary line. |

So each exit criterion, as written, is met. The findings in §6 are outside what the criteria
test, but F1 contradicts a recorded decision (D-0045) and the orchestrator's own merge note.

## 3. The D-0047 change to W06.3, W06.4, W06.5

I recovered the three scripts with the pre-implementation hashes from the repository's history
(`7ac1b8b3…`, `f1435b9a…`, `7c4d4874…`, in commit `98a8f9b` and two others) and diffed them
against the locked ones (`$S/old/`). The change is narrow:

- W06.3, W06.4: the expected signature was read from the fixture dictionary's `yiddish:` line
  (`לאדן(פון:)`); it is now the official spelling `לאָדן(פֿון:)` written as code points. The
  package's `prelude.swift` is the fixture with exactly one word replaced (`״גאנץ` → `״גאַנץ`),
  with a guard that fails if the fixture line changes.
- W06.5: the two expected words became `frobnicate־צאָל` and `http־קעפּל`.
- All three gained `spelling_guard`, which parses `CompiledSpellingTable.swift` itself (not
  through `gikh`) and fails if the table no longer maps the unpointed word to the literal
  official one.

Everything else (warning count, lines, candidates, exit codes, the dictionary comparison with
`לעקסיקאן.yaml.expected`, the control run) is unchanged. **Judgement: a legitimate correction,
not bending.** The design (AB §3.2) always said the CLI uses the compiled spelling table; the old
scripts expected the fixture's unpointed spelling in the output, which no implementation could
give while also passing W06.2's `gikh verify`. The expectations are fixed literals checked against
the table independently, not derived from the tool's output.

**Is D-0047 itself sound?** The rule (Mode B has one spelling; the tool writes the table's) is
sound. Three things about it are not quite right:

1. Its text says the tool writes the official spelling "in the Yiddish file, in its warnings and
   in the dictionaries". **The dictionaries are not.** `gikh to-yiddish --lexicon <fixture>`
   writes `yiddish: "לאדן(פון:)"` (unpointed) into `לעקסיקאן.yaml` (`$S/idx/proj/`), and W06.3
   passes because it compares with the unpointed `לעקסיקאן.yaml.expected`. A→B's `ambiguousWord`
   warnings also list senses in the lexicon's spelling. The code's behaviour is defensible (the
   dictionary's words are checked against the `--lexicon`, which is unpointed), but the decision
   record says otherwise (F6).
2. D-0047 names two scripts; three were changed.
3. Respelling is not neutral: it can land a name word on a keyword's word (F1). D-0047 endorses a
   `--lexicon` with unpointed words, which is exactly the input that triggers it.

**Is there now a gap where no test checks what it should?** Yes, one. The locked Swift tests use
the fixture's spelling table, which is empty, so they never exercise the respelling that D-0047
makes central: tamper T8 (B→A stops respelling dictionary entries) leaves all 27 W06 tests green.
It is caught only by W06.3.sh (`"פֿון" in "פֿון" could be from, of`) and W06.4.sh (output
differs). W06.2.sh still passes under T8. So the respelling path is covered, but only by two
scripts that each need a package build, and nothing covers a respelling that lands on a keyword
(F1).

**Exact only by accident?** In the fixture lexicon under the compiled tables (`$S/fixscan.py`):
`אפן` (name word `open`) respells to `אָפֿן`, which is the keyword `open`'s word, and `איז`
(`is`) is the keyword `is`'s word. The corpus uses both only inside compounds (`איז־אפן`,
`איז־ליידיק`), where the keyword rule does not apply, so the round trip is exact. Had the corpus
held a lone `open` in that sense, A→B would write the keyword `open` and B→A would read it back as
`open`: exact only because the keyword's English happens to equal the name. Not a defect in the
corpus, but it shows F1 is one fixture line away.

## 4. Tamper experiments (scratch copy, `swift test --filter W06_`)

| # | Change | Result |
|---|---|---|
| T1 | one letter of `corpus/names.gikh.expected` | red: `modeBIsTheGoldenFileByteForByte` |
| T2 | keyword collision warns but writes the Yiddish anyway | red: 3 tests |
| T3 | index never used | red: `bToAResolvesBothLoadsThroughTheIndex` |
| T4 | `untranslatedWords` never filled | red: 2 tests |
| T5 | no dictionary-3 additions | red: `storeModeBIsTheGoldenFileWithTwoProjectAdditions` |
| T6 | A→B output not formatted | red: 5 tests |
| T7 | first candidate written with no warning | red: 3 tests |
| T8 | B→A does not respell dictionary entries | **all 27 green**; W06.2.sh green; W06.3.sh and W06.4.sh red |

## 5. The five apps

Originals copied from `.mode-a/<app>/Sources` (and each `לעקסיקאן.yaml`) to `$S/apps/orig`. My
script `$S/apps/run.sh` (not the implementer's) runs `to-yiddish <Sources> -o b --project proj
--module <target>`, `to-english b -o c`, `cmp` of every file, `verify b`, `to-hybrid b -o h`,
`swiftc -parse` of every Mode C file found recursively. Module names are the `project.yml` targets.

| App | Files | Byte-exact back | to-yiddish warnings | to-english warnings | verify | Mode C parse errors | Project dictionary |
|---|---|---|---|---|---|---|---|
| cli (TextTool) | 7 | 7/7 | 0 | 0 | 0 problems | 0 | none created |
| swiftui (RecipeBook) | 8 | 8/8 | 0 | 0 | 0 problems | 0 | none created |
| charts (WeatherCharts) | 8 | 8/8 | 3 | 0 | 0 problems | 0 | unchanged |
| swiftdata (Library) | 10 | 10/10 | 1 | 0 | 0 problems | 0 | unchanged |
| viewer (GikhViewer) | 9 | 9/9 | 6 | 0 | 0 problems | 0 | unchanged |
| **total** | **42** | **42/42** | **10** | **0** | — | **0** | — |

All exits 0; `untranslated words: none` for every app. **The headline claim reproduces.** The 7
`private(set)` parse errors of the implementer's run are gone (task 0075 has landed).

**Latin in Mode B code.** My own scanner (`$S/latin.py`: drops comments, string text and regex
literals, keeps interpolations, reports every word with a Latin letter) finds exactly the 10 `set`
names the report lists (`Set` ×7, `set:` label ×2, `set־אַטריבוטירט־שטריקל`), and the to-yiddish
warnings name the same 10 spots. It also finds 44 hexadecimal literals in
`viewer/SyntaxHighlighter.gikh:318–322` (`0x00A1...0x00A7`, …): numbers, not names, but they are
Latin letters in code (note N1).

## 6. Findings

### Must-fix before W06 counts as done

**F1. A↔B is not keyword-aware: `gikh to-english` and `gikh to-yiddish` turn names into keywords
that `gikh fmt` (D-0045) refuses to create.** PROGRESS.md itself says the merge onto 0085 needed
"the A→B formatting step must use the keyword-aware formatter"; it was not done. Every A↔B path
still uses the table-only formatter or `spellWord` without keywords:
`Sources/GikhCore/AToBConverter.swift:70`, `Sources/GikhCore/BToAConverter.swift:17`,
`Sources/GikhCore/ABNames.swift:67` (used for every lexicon word and dictionary entry in B→A and in
A→B's dictionary-3 test), `Sources/gikh/TranspileCommands.swift:275` (Mode B input to
`to-yiddish`). And A→B's keyword-collision test (`AToBConverter.swift:319`) compares the *lexicon's*
spelling with the keyword table, before the respelling that step 6 then applies.

Reproductions (`$S/kw/`):

- **Real compiled tables, no `--lexicon`, B→A.** `h.gikh` = `פֿונקציע שאפן() {}` / `שאפן()`.
  `gikh fmt` leaves `שאפן` and warns (D-0045); `gikh verify` reports it; `to-hybrid` writes
  `func שאפן() {}` (the build compiles a function named `שאפן`). `gikh to-english h.gikh` writes
  `func init() {}` / `init()`, exit 0, **no warning**. The English means something else than the
  program that was built.
- **Real compiled tables, `to-yiddish` of a Mode B file.** Same `h.gikh`: `gikh to-yiddish h.gikh
  -o ty` writes `פֿונקציע שאַפֿן() {}`: a name rewritten into the keyword `init`, exit 0, no
  warning. `gikh fmt` on the same file refuses exactly this.
- **A→B with a `--lexicon` holding unpointed words** (what D-0047 endorses): a copy of the fixture
  lexicon plus `{שאפן: create}`, `{פאלש: wrong}`, `{גארנישט: nothing}`. `func create() -> Int`,
  `let wrong = create()`, `let nothing = wrong` → Mode B `פֿונקציע שאַפֿן()`, `לאָז פֿאַלש =
  שאַפֿן()`, `לאָז גאָרנישט = פֿאַלש`; exit 0, no warning; `gikh verify` says **no problems**
  (the output is already the keyword spelling); `to-english` gives `func init() -> Int { 1 }`,
  `let false = init()`, `let nil = false`, exit 0, no warning; the Mode C does not compile
  (`keyword 'init' cannot be used as an identifier here`).
- **With the real lexicon** A→B has no such case today: no non-keyword entry's Yiddish, and no
  respelling of one, equals a keyword's word, and no two entries share a Yiddish word
  (`$S/lexscan.py`). The A→B half therefore needs a project lexicon or a future lexicon change;
  the B→A and Mode-B `to-yiddish` halves happen now.

**What the rule should be** (my reading of D-0045 applied to A↔B): no A↔B step may produce or read
a keyword through a spelling change. Concretely:
1. A→B's collision test (AB §4.2 step 4) compares the Yiddish *as fmt will write it*
   (`spellWord` of the name) with the keyword table; a name whose written form would be a keyword's
   word, or a variant of one, stays English with the `keywordCollision` warning.
2. A→B's final step and `to-yiddish`'s Mode B path use `format(_:spellings:keywords:)`, and print
   its `keywordVariants` as `gikh fmt` does.
3. B→A's step 1 uses the keyword-aware overload, so a keyword variant stays as written and is read
   as the name the build compiled; it warns, like `verify`.
4. `ABEntryIndex.formatted` / `ABWords` pass `keywordWords`, so a lexicon word or dictionary entry
   is never respelled onto a keyword's word.
5. A locked test with a non-empty spelling table that includes a keyword variant (this also closes
   the T8 gap of §3).

### Should-fix (follow-up tasks)

**F2. Any operator declaration, and any non-ASCII declaration name, makes `gikh to-yiddish` fail,
with or without `--project`.** `AToBConverter.swift:342–399` (`additions`) asks for a dictionary-3
entry whenever the base name does not convert back word by word, and `==`, `+` or `café` never do.
`$S/p4`: `struct Point: Equatable { static func == (left: Point, right: Point) -> Bool … }` →
without `--project`: `needs a project dictionary entry … english ==(left:right:), yiddish
==(לינקס:רעכטס:)`, exit 1; with `--project`: `the entries to add do not load: … invalid signature
'==(left:right:)'`, exit 1, on every run. `$S/p2`: `let café = 1` at top level → `invalid
signature 'café'`, exit 1. The `.gikh` output is written and round-trips byte for byte in both
cases; only the exit status and the impossible entry are wrong. `==` in an `Equatable` type is
ordinary Swift, so every project with one fails today (the apps have none). Fix: no entry for an
operator base or for a name the converter left as written (English equals Yiddish); a test for
each.

**F3. The implementer's 13 choices are not in `DECISIONS.md`.** They are in the report §5 and
`docs/a-to-b.md` §11, but there is no D-entry accepting them (W05 had D-0043 for the same). The
project rule says decisions the design doc doesn't settle are recorded there. Two of them deserve
the user's eye: item 6 (a non-ASCII Mode A name; see F2) and item 1 (spelling; see F1/F6).

**F4. The respelling path has no locked test** (§3, tamper T8). Covered by F1's item 5.

**F5. `--index-store` with no `libIndexStore.dylib` stops `to-english` (exit 1)**
(`TranspileCommands.swift:340–349`), where AB §6.4 / design item 18 say that without a usable index
B→A writes the first candidate and warns. A store path that does not exist is the same (`$S/idx`,
`--index-store nostore` → exit 1). Probably better: one warning, then go on without the index.
Low priority; I could not hide the library to test the first case without touching the toolchain.

**F6. D-0047's text says the dictionaries are written in official spelling; they are not** (§3
item 1). Correct the record (or the code; the record is the easier and, I think, the right one,
since the dictionary is checked against the `--lexicon`'s words).

### Notes

- **N1.** Hexadecimal literals (`0x00A1`) are Latin letters in Mode B code (44 in the viewer app).
  W09x.5's English scan must decide whether numbers are exempt; the design lists string text, SF
  Symbol names and `MARK:`/`TODO:` only.
- **N2.** Platform names in `#available(watchOS 10, …)` are translated word by word if the lexicon
  has the words (today `watch`, `vision`, `mac`, `i`, `OS` are all missing, so they stay, with
  warnings). AB §4.5 already records this for `@available`; it applies to `#available` too.
- **N3.** AB §4.4 says a keyword token with no table row "is an error in the CLI"; the code copies
  it with a warning (choice 5). Harmless with the real table (all 114 spellings).
- **N4.** A project dictionary file that is only `format: 1\nnames:\n` does not load (`'names'
  must be a list`), so `to-yiddish --project` cannot start from it; it must start from no file.
  The writer and the loader disagree on the empty file; worth one line in AB §5.3.
- **N5.** The implementation report is stale at the merge: §2 says 360 tests (now 396), §4 says 7
  parse errors (now 0), §10 is "in progress" and the report ends `VERDICT: NOT DONE — in
  progress`; PROGRESS.md line 179 still says "W06 is implemented, not merged".
- **N6.** The C layer looks memory-safe: callbacks are synchronous, every context object is used
  after its `apply` call so it outlives it, error objects are disposed on every path, strings are
  copied before the readers are disposed. A partly failed `gis_load` (return 2) leaks the `dlopen`
  handle and is never retried (the result is cached per process); harmless.
- **N7.** Index columns: the map's `swiftColumn` and the index's column are both UTF-8 byte
  columns; W06_3 checks calls at columns 57 and 93 of a line full of Yiddish, so a mismatch would
  show.
- Nothing hard-coded for a fixture (no fixture name or word in the sources).
- Probes that showed no problem (all with the real tables, `$S/p1`–`$S/p6`): acronyms (`URL` →
  `ור״ל`), digits, `_`/`__` prefixes, `snake_case`, backticked names and backticked keywords
  (`` `default` ``, `` `init` ``, `` `class` ``), `$isOn`, `$0`, key paths, division, `#if DEBUG`
  (kept, warned), `#selector`, `@objc`, `#available`, a multi-line string with `\(…)`, `\\(` and
  `/(`, raw strings with `\(x)` and `\#(…)`, a bare regex (rewritten, warned), CRLF, no trailing
  newline, an empty file, non-ASCII names, a Mode A file that does not parse (error with position,
  nothing written), two-sense words (`set`, `open`; warned, kept). Comments and string text are
  never changed except the two announced rewrites.

### Was anything bent?

No. The locked tests are byte-identical to the test writer's delivery and were not touched by the
implementation; the three changed scripts were changed in their expectations only, to the
spelling the design always prescribed, with independent guards (§3). The implementation contains
nothing aimed at a fixture.

VERDICT: AGREE WITH FINDINGS — W06.1–W06.5 met and the five apps reproduce (42/42, 0 parse errors); must-fix F1: A↔B ignores D-0045 and to-english/to-yiddish turn names into keywords; should-fix F2 (operators and non-ASCII names make to-yiddish exit 1)
