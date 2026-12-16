# Triage of the tasks that are neither `done` nor `wontfix` (W12.2 inventory)

Read-only lane: no code, test or task status was changed. Method: tasks listed mechanically from the front matter of
`tasks/0*.md`; each row checked against the tree (grep of `Sources/`, `Tests/`, `docs/`, `lexicon/`, `bibliotek/`,
`scripts/`, `DECISIONS.md`, `PROGRESS.md`, `QUESTIONS.md`, `evidence/`). No build or test run. One attempt to run
`gikh bridge --missing-words` (0096) timed out after 90 s on the busy machine and is reported where it matters.
Pass/fail of checks is taken from `PROGRESS.md` and the logs under `evidence/`, not re-run; every row says what it
did not verify. Evidence paths proposed for `ALREADY-DONE` rows were checked to exist.

## Mechanical inventory

231 task files. 96 are neither `done` nor `wontfix`: 76 `open`, 20 `review` (none `in_progress`, `blocked`).
The validator passes on all 231 (`python3 scripts/validate_tasks.py`).

| Waypoint | Count | | Waypoint | Count |
|---|---|---|---|---|
| W04 | 1 | | W09 | 50 |
| W05 | 1 | | W10 | 6 |
| W06 | 6 | | W11 | 16 |
| W07 | 8 | | W12 | 2 |
| W08 | 6 | | | |

Status by class: ALREADY-DONE 19 `review` + 11 `open`; SUPERSEDED 3 `open` + 1 `review`; every other class is `open`.

## Counts per class (96 rows so far)

| Class | Count |
|---|---|
| ALREADY-DONE | 30 |
| DEFER | 19 |
| LARGE | 13 |
| NEEDS-SCREEN | 4 |
| NEEDS-USER | 2 |
| SMALL | 24 |
| SUPERSEDED | 4 |

Note on the classes: `ALREADY-DONE` means every acceptance criterion is met today on the evidence named in the row
(the orchestrator should still read the named file before closing; "Not verified" says what I did not open).
`LARGE` rows 0098 and 0100 are really "small once 0227 is merged"; they are `LARGE` only because 0227 is.

## SMALL tasks in at most four lanes

- **Lane 1, documentation and translation (no code, no lock):** 0058 (docs route: a DECISIONS entry plus one paragraph in
  `docs/mode-b-lexer.md` §7.1), 0082 (one line of `examples/cli/SYMBOLS.md`), 0174 (write the m5 limit into
  `docs/b-to-c.md`; best with the 0183 documentation), 0196 (one probe, then fix the sentence in `docs/b-to-c.md`
  §4.17), 0216 (a limit paragraph or one warning), 0190 (candidate words for `default` and `init`, to the user).
- **Lane 2, transpiler and tools (GikhCore A→B/B→C, fmt, the `gikh` commands; tests first):** 0115 (attribute names
  through A→B→C), 0133 (audit exit-2 wording; A→B check of a `macro` declaration's name), 0161 (A→B leaves
  `type(of:)` and `TaskPriority.background` English; do with 0207), 0179 (`Double(n)` in an own `Date` extension),
  0199 (a test that pins the ruled canonical words), 0202 (`bridge --generate` refuses an unknown option), 0217
  (follow-ups of the spelling review in the fmt and lexicon commands, plus docs).
- **Lane 3, the one library writer (`bibliotek/`, generator, goldens):** 0159 (default-argument test), 0220
  (`ArgumentHelp` wrapper and the to-yiddish report), 0231 (accessor rule documented, dropped setters recorded,
  duplicate Clang item). Not before 0227 is merged: only one task touches the generator at a time.
- **Lane 4, locked scripts, one reviewed lock change for the lot (one decision entry, one reviewer):** 0117 (W07.8 guard
  and the W01.7 comment), 0126 (the W06 temporary-directory helper), 0203 (W09x.10 against a stale build). 0058's code
  route (two keywords) can join it.
- **After 0227 (scripted evidence runs, not a lane):** 0096, 0097, 0103, 0229, 0230.

## LARGE tasks in a recommended order, with dependencies

1. **0227** Yiddish macro declarations (in progress: tests lane running). Unlocks 0098, 0100, 0229, 0230 and the W11
   tag. The final merge waits for the screen (W09x.9 on `@State`, D-0172 item 7). Library writer, 6-10 h.
2. **0183** the English-labelled twin (L, a day; transpiler files, so it can run beside 0227). A condition of
   `w09-done`; supersedes 0137, 0163, 0166 and carries 0174's documentation. No held tests exist yet.
3. **0131** autoclosure rule H2 (M-L; generator and two lock changes; priority 1 before `w09-done`, D-0090). After 0227
   (same files).
4. **0221 with 0181** CGFloat/Double wrappers and the Foundation-only case (M; generator; removes three known-difference
   entries by lock change). After 0131.
5. **0198** a ligature mixed with a two-letter digraph (S-M; spelling files; independent of the others, any time).
6. **0207 with 0161** library members without a wrapper (L; B→C rules). After 0183 (same files).
7. **0214 with 0178** names Swift needs in English; the SwiftData crash (L; decisions first). After 0207 and 0227.
8. **0219** statics through a concrete type (M; generator, W07.8 lock change). After 0221.
9. **0226** key paths that name a wrapper (L; design first). After 0183. DEFER is the alternative (see its row); 0232
   depends on it and is DEFER.
10. Screen work in parallel to all of the above whenever the screen is unlocked: 0224, then 0223, then 0225 (W10); also
    0136, and the screen steps inside 0227 and 0230.

## Contradictions with `PROGRESS.md`, decisions and the task files

- `PROGRESS.md` "Tasks: 69 open, 19 in review, 97 done, 4 withdrawn" (section "Running right now") is stale: today 76
  open, 20 review, 231 files.
- W04 to W08 are tagged and every named check passes, yet 12 of their tasks are still `open` or `review`
  (0017, 0042, 0052, 0063, 0065, 0066, 0074, 0079, 0080, 0083, 0084 and 0123): all `ALREADY-DONE`. 0017 even says "stays
  open until W04 proves it in all three build paths", and `evidence/W04/check.log` records W04.4 and W04.4b passing.
- `review` tasks whose independent review exists and agrees: 0138, 0139, 0141, 0146, 0151, 0155, 0156, 0164, 0201.
- Task 0228 is `open` although every task it names is already `wontfix` with the evidence in place
  (`evidence/W11/0228-report.md`); 0229 likewise except for the 0098/0100 step that waits on 0227.
- Tasks 0186 and 0187 are `open` with `evidence = []` although the spelling pass (D-0153) carried them out and the
  review `evidence/W09/0186-review.md` exists. Open residues are their own tasks (0198, 0200).
- 0149 is `open` although task 0213 (done, D-0163 item 5) settled it and `docs/b-to-c.md` lines 1339-1346 say so.
- 0140's review verdict was DISAGREES (evidence/W08/0138-0141-review.md F1) and task 0163 "fixed" it, but review 28
  DISAGREED with that fix and D-0139 replaced the rule by the twin (task 0183, not implemented, no held tests): the
  sentence in `PROGRESS.md` that the own-initializer corner is "settled by an English-labelled twin" describes a decision,
  not code. 0183 is a condition of `w09-done`.
- `PROGRESS.md` says W10's viewer "already has all five features in code"; tasks 0223 and 0224 are what stand between
  that and any W10 check passing (all six need the screen).
- `docs/w11-plan.md` closes 0096, 0097, 0103 as `done` through 0230; no evidence file of those runs exists
  (`evidence/W11/0096-missing-words.txt` and the like are absent), so they cannot be closed today.
- `done` and `wontfix` tasks: all 135 have a non-empty `evidence` list, every path exists, and every path is under
  `evidence/` (checked mechanically). Open and `review` tasks that list evidence: every path exists. Nothing is missing.

## The ten most consequential rows

1. 0183 the twin: LARGE, no tests yet, a condition of `w09-done`, supersedes three tasks.
2. 0227 macros: in progress, unlocks the W11 close (0098, 0100, 0229, 0230).
3. 0131 autoclosure trailing closure: LARGE, priority 1 before `w09-done`, two lock changes.
4. 0214 custom `main`/`CodingKeys`/option names/SwiftData model names: LARGE, silent in ordinary programs.
5. 0181 and 0221 CGFloat/Double: a silent overload difference with no probes.
6. 0207 with 0161: library members without a wrapper; `type(of:)` is an ordinary-program feature.
7. 0198 mixed ligature/digraph: four keywords silently become names.
8. 0224, 0223, 0225 (W10) and 0136: all of W10 waits for the screen.
9. 0188 and 0192: the name ביבליאָטעק and the release's publication wait for the user.
10. The 30 `ALREADY-DONE` rows: closing them takes the open count from 96 to 66 on evidence that already exists.

## Proposed deferrals (19), each with the sentence for `DECISIONS.md`

They are in the table as class `DEFER`; the reason is the first sentence after "Reason for DECISIONS.md". The common
ground is the stopping rule of D-0164 (only findings that touch the apps or an ordinary program block) and that no
app, check or ordinary program is affected today. `0188` and `0192` are `NEEDS-USER`, not deferrals, and `0226` is
`LARGE` with a DEFER alternative stated in its row.

## The table

Same content as `open-tasks-triage.tsv`. For ALREADY-DONE the last field names the `evidence = [...]` to enter; for the other classes it says what to do.

### 0017 Module-name mechanism for ״/־

- waypoint W04, kind decision, status `open`; **class ALREADY-DONE**, confidence high
- Evidence today: D-0022 settled it (B→C writes the mangled name). Check W04.4 (Mode B hello with a Yiddish-named module via swift build and gikh compile) and W04.4b (xcodebuild) PASS in evidence/W04/check.log (lines 50-51); W01.1 passes too. The task's only open condition ("stays open until W04 proves it in all three build paths") is met.
- Evidence to record: evidence = ["evidence/W04/check.log"]

### 0042 SlashFlip.toModeB converts a bare regex silently

- waypoint W06, kind bug, status `open`; **class ALREADY-DONE**, confidence medium
- Evidence today: Settled for A→B by W06 (D-0041 decision 11; B1 answered, D-0147): A→B rewrites a bare regex as #/…/# with the warning "bare regex literal written as #/…/#" (pinned in locked Tests W06_0_Parts, W06_1_Golden; W06.1 PASS). toModeB is never handed a bare regex. evidence/W06/implementation-report.md §8 states 0042 closes with W06. The raw function still maps a bare regex silently if called directly (no test), which the task itself calls out of scope.
- Evidence to record: evidence = ["evidence/W06/implementation-report.md","evidence/W06/check.log"]
- Not verified: Did not run toModeB on "let r = /abc/" to see current output

### 0052 NameMap/NameConverter/VariantRewriter compare String equality

- waypoint W06, kind bug, status `open`; **class ALREADY-DONE**, confidence high
- Evidence today: Criterion's second branch ("every caller shown to normalize first") met: evidence/W06/implementation-report.md §8 ("B→A formats first; every lookup compares exact scalars of fmt-spelled text"), and line 138 shows a presentation-form אַ (U+FB2E) round trip giving identical English; W06_2_RoundTrip and W06_4 suites pass (W06.2, W06.4 PASS in evidence/W06/check.log).
- Evidence to record: evidence = ["evidence/W06/implementation-report.md","evidence/W06/check.log"]

### 0058 Keyword list: accesses/initializes; experimental exclusion

- waypoint W05, kind bug, status `open`; **class SMALL**, confidence high
- Evidence today: Not done. grep: `accesses`/`initializes` are in no Sources file, lexicon file or docs/mode-b-lexer.md; D-0029's follow-up note (DECISIONS.md:963-965) names the task and nothing later settles it; docs/mode-b-lexer.md has no "experimental" sentence in §7.1. Needs a reviewed lock change (KeywordTable is checked by locked tests: keyword count 115) plus suggested words (suggestions are allowed to agents, canonical words are the user's) or a one-paragraph decision "not added, because" plus the §7.1 sentence.
- Action / reason: docs-only route: DECISIONS.md entry + one paragraph in docs/mode-b-lexer.md §7.1 (no lock change). Code route adds two keywords through a reviewed lock change (about 1 h plus review).

### 0063 W07 locked tests and fixtures

- waypoint W07, kind test, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Met: tests written (evidence/W07/tests-report.md: 52 then 67 test functions), committed and locked (Tests/GikhCoreTests/W07_* exist and are in tests.lock); hashes in evidence/W07/tests-before-lock.sha256; w07-done tagged and every W07 check passes (evidence/W08/check-non-gui-486d64c.log). The deferred "dictionary 5 through B→C" test is present as W07_6_BToC.
- Evidence to record: evidence = ["evidence/W07/tests-report.md","evidence/W07/tests-before-lock.sha256"]

### 0065 W07 checks W07.1–W07.7

- waypoint W07, kind test, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Met: scripts/checks/W07.1..W07.11.sh exist and are locked; evidence/W07/checks-report.md; run for real in evidence/W08/check-non-gui-486d64c.log (W07 lines PASS) and since (W07.1, W07.9 renewed, PROGRESS 2026-12-15T12:05Z).
- Evidence to record: evidence = ["evidence/W07/checks-report.md","evidence/W08/check-non-gui-486d64c.log"]

### 0066 Review W07, tag w07-done, push

- waypoint W07, kind chore, status `open`; **class ALREADY-DONE**, confidence medium
- Evidence today: Met: tag w07-done exists locally and on the remote (git ls-remote); independent reviews evidence/W07/review.md, review-2.md (DISAGREE on G1, fixed after), review-3.md (the final one); check run evidence/W08/check-non-gui-486d64c.log (94 lines, 85 PASS; the one FAIL there is W09.0 which is W09's, and was run from a scratch dir).
- Evidence to record: evidence = ["evidence/W07/review-3.md","evidence/W08/check-non-gui-486d64c.log"]
- Not verified: Did not read review-3 verdict line to the end (grep found no explicit "VERDICT: AGREE" line); PROGRESS says "independently reviewed three times"

### 0074 W08 tests and fixtures

- waypoint W08, kind test, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Met: evidence/W08/tests-report.md (88 functions, 50 fixtures), locked (Tests/GikhCoreTests W08_*), hashes in evidence/W08/tests-before-lock.sha256; w08-done tagged.
- Evidence to record: evidence = ["evidence/W08/tests-report.md","evidence/W08/tests-before-lock.sha256"]

### 0079 One index-store reader for W06 and W08

- waypoint W06, kind chore, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: The one open point (task body 2026-12-06) is answered: D-0066-era W08 decision item 5 (DECISIONS.md around line 2249) records "CompilerIndexOccurrence and IndexOccurrence stay two public types over the one internal reader (IndexStoreLibrary); task 0079's one reader is met at that level". Sources/GikhCore/IndexStoreLibrary.swift is the single reader; grep shows both types exist.
- Evidence to record: evidence = ["evidence/W08/tests-report.md"] (plus cite DECISIONS.md item; no evidence/ file records it: the closing note can name D-entry in closed_reason)
- Not verified: Which D-number holds the "stay two types" item (line 2249 of DECISIONS.md, entry not named in my grep); no evidence/ file dedicated to it

### 0080 W06 tests and fixtures

- waypoint W06, kind test, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Met: evidence/W06/tests-report.md, Tests W06_* locked, w06-done tagged.
- Evidence to record: evidence = ["evidence/W06/tests-report.md","evidence/W06/tests-before-lock.sha256"]

### 0082 Yiddish product names; stale notes in cli SYMBOLS.md

- waypoint W09, kind feature, status `open`; **class SMALL**, confidence medium
- Evidence today: First criterion met: PRODUCT_NAME is Yiddish in all five examples/*/project.yml (טעקסט־געצײַג, ״רעצעפּט־בוך, ״וועטער־דיאַגראַמען, ״ביכערײַ, ״גיך־קוקער); W09 build checks pass on them. Second criterion not met: examples/cli/SYMBOLS.md line 38 still lists `#if DEBUG` although neither examples/cli/Sources nor examples/cli/mode-a contains it. No `commandName` string exists in the cli original, so that clause is vacuous.
- Action / reason: One-line edit of examples/cli/SYMBOLS.md (documentation only); then close with evidence of the project.yml names (no evidence/ file records them: cite evidence/W09/cli/ build log or add a grep log under evidence/W12/).
- Not verified: Whether examples/cli/SYMBOLS.md is under a lock root (if hash-pinned by W09 checks the edit needs a lock change); the "Mode A report" the task names was not found

### 0083 W06 checks in scripts/checks

- waypoint W06, kind test, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Met: scripts/checks/W06.1..W06.9.sh locked; evidence/W06/checks-report.md; W06.1-W06.7 PASS in evidence/W06/check.log.
- Evidence to record: evidence = ["evidence/W06/checks-report.md","evidence/W06/check.log"]

### 0084 W08 checks W08.1–W08.4

- waypoint W08, kind test, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Met: scripts/checks/W08.1..W08.4.sh locked; evidence/W08/checks-report.md; run in evidence/W08/check-non-gui-486d64c.log (W08 lines PASS; W08.1 renewed under D-0155/D-0169).
- Evidence to record: evidence = ["evidence/W08/checks-report.md","evidence/W08/check-non-gui-486d64c.log"]

### 0096 Fallback: framework symbols with missing words stay unwrapped

- waypoint W11, kind fallback, status `open`; **class SMALL**, confidence medium
- Evidence today: docs/w11-plan.md §5 (row 0096) and D-0172 item 6 (Q5) plan to close it `done` from the empty `gikh bridge --missing-words` run; PROGRESS records W09.0 (which includes "missing-words prints nothing") passing. No evidence file of the empty run exists yet; scheduled in task 0230.
- Action / reason: Run `gikh bridge --missing-words` and `gikh bridge --verify-dictionary` on the example selection, save the empty output under evidence/W11/, close done (part of 0230)
- Not verified: Could not run `gikh bridge --missing-words` (timed out at 90 s on a busy machine); relied on PROGRESS' W09.0 PASS

### 0097 Fallback: declarations using features the generator does not copy

- waypoint W11, kind fallback, status `open`; **class SMALL**, confidence medium
- Evidence today: Plan (docs/w11-plan.md §5, D-0172 Q5) is `done` with a compile test of `״פֿאַר־יעדן(0..<3) {…}` in Mode B, to be done in 0230. bibliotek/manifest.yaml still lists 15 `unsupported-feature` items. examples/charts/Sources/WeatherStore.gikh already has `0..<טאָג־צאָל` in a for loop and the apps build in Yiddish, but a ForEach(0..<n) compile test is not recorded.
- Action / reason: One Mode B compile test of ForEach(0..<n), log under evidence/W11/ (task 0230)
- Not verified: Whether any app already builds a ForEach over a literal range in Mode B (not grepped)

### 0098 Fallback: macros and @main written in English

- waypoint W11, kind fallback, status `open`; **class LARGE**, confidence high
- Evidence today: Waits on task 0227 (Yiddish macro declarations for State/Observable/Model/Query/Predicate; tests lane running). Evidence for the part 0227 cannot remove (@main, Attribute/Relationship/Transient) is already in evidence/W11/wontfix/0098/ (task body says so). Plan: after 0227 merges, set wontfix citing D-0172 item 3.
- Action / reason: Depends on 0227 (generator feature, size M: about 4-8 h with review); then close wontfix with evidence/W11/wontfix/0098/{repro.swift,compiler.txt,expansion.txt,run.txt}
- Not verified: Existence of those four files not individually listed

### 0100 Fallback: members inside #Predicate/#Expression English

- waypoint W11, kind fallback, status `open`; **class LARGE**, confidence high
- Evidence today: Same as 0098: name of the macro is 0227; the members are impossible (evidence/W11/wontfix/0100/: compiler error and DIFFERENT: run). Close wontfix after 0227.
- Action / reason: Depends on 0227; then close wontfix with evidence/W11/wontfix/0100/{repro.swift,compiler.txt,run.txt}

### 0103 Fallback: symbols whose name is another keyword's word stay unwrapped

- waypoint W11, kind fallback, status `open`; **class SMALL**, confidence high
- Evidence today: First criterion met today: `grep -c "reason: keyword-word" bibliotek/manifest.yaml` = 0. Second is a standing rule. Plan: close done in 0230 with the manifest grep.
- Action / reason: Save the grep output (0 matches) under evidence/W11/ and close done (part of 0230)

### 0114 gikh scan and the selection: enclosing-types flag, Harness, math functions…

- waypoint W09, kind feature, status `open`; **class DEFER**, confidence medium
- Evidence today: Eight sub-items. Not done: `--enclosing-types` exists nowhere in Sources/Tests. Its purpose (a selection that the scan reports as complete) is met by W09.0 passing ("gikh scan --format diff of the five apps has no + line", PROGRESS). Harness scanning moved to task 0222 (merged, D-0174). The remaining sub-items (NSRange(_:in:) selection, W04.5 xcodebuild log retention, `static let configuration` silently renamed) are partly taken by tasks 0138 (review) and 0214.
- Action / reason: Reason for DECISIONS.md: the gate this task served (W09.0, selection complete for the five apps) passes without the flag; the flag only proposes additional selectable types. Lost: a tool convenience for a future selection; the protocol-requirement rename hazard (cli `static let configuration`) is separately covered by 0214.
- Not verified: Whether the `static let configuration` hazard is fully covered by 0214 (read only its title)

### 0115 Check @available and other attribute names through A→B→C

- waypoint W09, kind chore, status `open`; **class SMALL**, confidence medium
- Evidence today: No evidence file exists for it (grep of evidence/ for 0115 finds only the task). All five apps convert and build in Yiddish with @main, @MainActor, @State, @Query, @Model etc., so the main attribute names work in practice; the systematic list (@available, @discardableResult, @escaping, @Sendable, @objc, @_spi_available) through the real tables is not tested.
- Action / reason: One test or script that runs a file with each attribute through to-yiddish → compile → to-english; fix or record fallbacks (about 1 h if nothing breaks)
- Not verified: Which attributes the apps cover (not grepped one by one)

### 0117 W07.8 sweep guard; W01.7 NO_COLOR comment

- waypoint W09, kind chore, status `open`; **class SMALL**, confidence high
- Evidence today: Not done: scripts/checks/W01.7.sh line 13 still says NO_COLOR is "deliberately not set"; W07.8.sh has no handling of a failed build without an `error:` line (grep for status/rc found nothing). Both are lock changes of scripts.
- Action / reason: Reviewed lock change of two scripts (decision entry, reviewer sign-off); about 1 h plus one review round. Alternative DEFER: hardening of a passing check

### 0118 Follow-ups of the 0091 review and the 0104 implementation

- waypoint W09, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Mixed bag of seven items (index-store warning, loader/writer agreement of `names: ~`, loud B→A position pairing, CRLF dictionary append, `-I` exposure in gikh compile, uncovered fallback contexts). D-0120 dropped the variadic-heuristic item. None is recorded as done.
- Action / reason: Reason for DECISIONS.md: per D-0164 only review findings that touch the apps or an ordinary program block; these are edge cases of index stores, CRLF dictionaries and rare patterns. Lost: silent fallback to formatted positions in B→A (F-3) and the `-I` exposure, both on unusual input.
- Not verified: Did not test each item against the current code

### 0119 The example apps lay out right to left

- waypoint W09, kind feature, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: All four criteria met: D-0089 chose `AppleTextDirection` in each App.init() plus `developmentLanguage: yi`; evidence/W09/rtl-report.md (cost per mechanism §, charts time axis §3 with recommendation, I5 answered) and 10 screenshots in evidence/W09/rtl/; the Yiddish sources contain the set call (examples/charts/Sources/WeatherChartsApp.gikh:8, examples/swiftdata/Sources/LibraryApp.gikh:8).
- Evidence to record: evidence = ["evidence/W09/rtl-report.md","evidence/W09/rtl/07-recommended-yi-plus-textdirection.png","evidence/W09/rtl/originals.diff"]
- Not verified: originals.diff existence not listed (check before use); fresh launch screenshots of the final apps wait on the screen (W09x.8/.9)

### 0122 ParseStrategy.iso8601 wrappers forward to the wrong declaration

- waypoint W07, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done: bibliotek/manifest.yaml still has both `iso8601` ParseStrategy entries (lines 302, 325 area) and no library-wide forwarded-declaration check exists (grep of DECISIONS.md after D-0110 shows no closure). The gen-round review (evidence/W07/gen-round-review.md F4, F5) says 14 more wrappers forward to a sibling and `frame()` flips deprecated overloads with the same effect; no call changes meaning today.
- Action / reason: Reason for DECISIONS.md: no call in the five apps changes meaning (resolution parity W09x.11 passes on reviewed lists) and the wrapper forwards to a sibling with the same effect; a library-wide USR check is a hardening. Lost: a guarantee for library members the apps do not use.
- Not verified: Did not diff manifest vs index for the 16 wrappers

### 0123 Eleven words so that no overload family is withheld

- waypoint W07, kind translation, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Met: all eleven English words (parsing, comparator, criteria, indicators, maximum, neutral, ticks, modifiers, coordinate, kinds, edges) are present in lexicon/suggested.yaml and lexicon/candidates.yaml and in none of canonical.yaml (grep); report evidence/translations/families-words-report.md; W09.0 ("gikh bridge --missing-words prints nothing") passes per PROGRESS.
- Evidence to record: evidence = ["evidence/translations/families-words-report.md","evidence/W07/0110-tests-report.md"]
- Not verified: Did not run `gikh bridge --missing-words` or the lexicon check myself

### 0126 W06 tests never remove their temporary directories

- waypoint W06, kind chore, status `open`; **class SMALL**, confidence high
- Evidence today: Still true: Tests/GikhCoreTests/W06Support.swift:223-227 creates gikh-w06-* under the temp dir and nothing removes it.
- Action / reason: Reviewed lock change of the locked helper (add removal or a check-script cleanup); about 1 h plus review. Hygiene only

### 0130 Findings of the W09 check scripts (scan own extension method; @main; stale checklists)

- waypoint W09, kind bug, status `open`; **class ALREADY-DONE**, confidence medium
- Evidence today: F2 (own extension member not reported; CGPoint.y, DismissAction): fixed by tasks 0121/0125/0138 and W09.0 passes (D-0104, evidence/W08/0130-implementation-report.md); F3 (@main row, class `attribute` in the fallback table, PROGRESS table column) present; F5 (stale CHECKLIST lines) is checked by W09a.1..W09e.1 which PASS (PROGRESS: every W09 check that needs no screen passes). F1, F4 were notes. Regressions of F2 are tracked in 0141 and 0164.
- Evidence to record: evidence = ["evidence/W08/0130-implementation-report.md","evidence/W09/0157-0158-green-all.log"]
- Not verified: Did not open the green-all log to confirm the W09x.1 and W09.0 lines

### 0131 @autoclosure with generic/function result is reachable by a trailing closure (rule H2 wrong)

- waypoint W07, kind bug, status `open`; **class LARGE**, confidence high
- Evidence today: Not done. D-0090 (DECISIONS.md ~3289-3299) says task 0131 has priority 1 and must be done before w09-done; no later decision amends D-0074 item 4. Needs tests first, generator change (@_disfavoredOverload back where the rule says), D-0074 item 4 amended, and TWO reviewed lock changes (W07.8 `reachable_params`, W07.9 fixture cases 14/15). Consequence today: a loud compile error (`f["z"] { 5 }` ambiguous), not a silent change.
- Action / reason: Size M-L (4-8 h: tests lane, implementer, lock-change review). Touches Sources/GikhCore Bibliotek*.swift, scripts/checks/W07.8.sh, W07.9.sh. Before w09-done per D-0097. Candidate for the library writer lane

### 0132 Follow-ups of the 0106 review: probe unit tests; Latin-letter list

- waypoint W07, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done (the review's should-fix unit tests and the Latin range U+1D400-1D7FF note are not recorded anywhere).
- Action / reason: Reason for DECISIONS.md: D-0164 stopping rule; these are tests and a documented limit of the type-probe tool, not behaviour of the apps or an ordinary program. Lost: unit coverage of the probe's pure functions (the probe's results are covered by the W07 checks).
- Not verified: Did not check whether some of these unit tests were added by later tasks (0105/0108)

### 0133 Follow-ups of the 0121 review: audit exit-2 wording; A→B and a macro declaration's name

- waypoint W08, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done. Sources/GikhCore/Audit.swift and Sources/gikh/ToolingCommands.swift:662 still say "sources, not the build directory or the index store"; the A→B macro-declaration check (AToBConverter `#`-keyword test) is not recorded as changed. The second item becomes live when task 0227 declares Yiddish macros in the library.
- Action / reason: Two edits with tests first: reword the exit-2 message (the locked test pins only the prefix `gikh: ` and `Mode C`), and make A→B test the name in a `macro` declaration (docs and lexicon --add refusal message). Same files: Audit.swift, AToBConverter.swift, LexiconEditing.swift
- Not verified: Whether the wording was changed under another task; only grep for the old phrase

### 0135 B→C review follow-ups: memberwise label; attributes without a report row; prepass ordering check

- waypoint W09, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: First point done with task 0134 (task body). Remaining: report rows for `@autoclosure`/`@unknown` (task 0127 landed three words; fallback table has an `attribute` column), the prepass-ordering check with non-empty facts (plan R13), the associated-type `where` rule pin, and promoting Tests/Fixtures/T0134/held/meaning.sh to a numbered check. No evidence that these were done.
- Action / reason: Reason for DECISIONS.md: D-0164; the memberwise point (the one that failed to compile) is done; the rest are extra checks and report rows for attributes no app uses. Lost: a check that the plugin prepass is ordered right when facts are non-empty (the five apps build, so the ordering works in practice).
- Not verified: Whether R13 was covered by the release acceptance run (D-0163)

### 0136 W09 UI helper: hit test misses a click-taking window; two smaller points

- waypoint W09, kind bug, status `open`; **class NEEDS-SCREEN**, confidence medium
- Evidence today: Not done. The GUI helper is locked (reviewed lock change needed) and can only be exercised on the unlocked screen. It is a safety refinement of the helper (events landing outside the app's window), not a result.
- Action / reason: Needs the unlocked screen to test T1/T2/T3 and a reviewed lock change. DEFER candidate if the screen stays unavailable: reason "the helper already refuses on a hit test; the residual is a floating click-taking window of another app"; lost: a stricter guarantee against stray clicks

### 0137 self.init(…) inside an extension initializer is not a memberwise call

- waypoint W09, kind bug, status `open`; **class SUPERSEDED**, confidence medium
- Evidence today: Not done; replaced in spirit by the twin rule (D-0139, task 0183), which decides what an own initializer on a type means. Whether any example app uses the idiom is not recorded; all five apps build and pass W09x.11, so none breaks. Loud failure, not silent.
- Action / reason: Superseded by task 0183 (twin, D-0139): re-test the `self.init`/`Self.init`/`.init` forms against the twin once it lands, then close done or wontfix. Keep open until then
- Not verified: Whether D-0139's twin covers `self.init(...)` in extensions

### 0138 Selection gaps: sin(_:), NSRange(_:in:), App.init()

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Implemented (impl-gen2, D-0111, D-0115; regenerated at 8cb0992); independent review evidence/W08/0138-0141-review.md: 0138 agrees with follow-ups; W09.0 passes (scan has no + line, charts and viewer errors gone).
- Evidence to record: evidence = ["evidence/W08/0138-0141-review.md","evidence/W09/W09.0-with-target-facts-8cb0992.log"]

### 0139 ArgumentParser property wrappers: wrappedValue label, initializer families

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Implemented (D-0111 item 2, D-0115); review evidence/W08/0138-0141-review.md agrees with follow-ups; the cli's per-file type check had 0 errors and W09a checks pass.
- Evidence to record: evidence = ["evidence/W08/0138-0141-review.md","evidence/W07/gen2-tests-report.md"]

### 0140 swiftdata: ModelContainer(for:configurations:) has no exact match

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Implemented (D-0111 item 3, D-0115): swiftdata per-file check 0 errors. The review (evidence/W08/0138-0141-review.md) DISAGREED on the own-initializer rule it introduced (F1): that rule is replaced by the twin (D-0139, task 0183) and tracked there, not here. The original criteria (type-check clean; the call resolves to the English twin's declaration) hold: W09d.11 passes with a one-line known-differences list that does not include LibraryStore:37 (scripts/examples/known-differences/swiftdata.txt).
- Evidence to record: evidence = ["evidence/W08/0138-0141-review.md","evidence/W09/0157-0158-W09d.11-head.log"]
- Not verified: Did not open W09d.11 log to confirm it ran after D-0139/0204 changes

### 0141 Scan: an own name of any kind hides a framework static member

- waypoint W08, kind bug, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Implemented (D-0115 item 7: the prototype's rule with the limit D-0110 accepts); review evidence/W08/0138-0141-review.md: 0141 agrees with follow-ups (F4 became task 0164). W08 checks pass (W08.1 renewed under D-0155/D-0169).
- Evidence to record: evidence = ["evidence/W08/0138-0141-review.md","evidence/W08/check-non-gui-d493d5d.log"]
- Not verified: Did not read the 0141 section of the review line by line; the d493d5d log is a later run of the W08 checks (not opened)

### 0142 Overload families: fewest-parameters stand-in lets a call take a sibling

- waypoint W07, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done. The reviewer reproduced it only in a constructed fixture; "no such family is in today's library". The second criterion (a check that fails if such a family enters the real manifest) is not present.
- Action / reason: Reason for DECISIONS.md: no family of that kind exists in the real manifest and no app is affected (D-0164). Lost: protection if a future family of that shape is selected.
- Not verified: Did not enumerate the manifest families

### 0143 scan refuses some complete index stores; no way to leave a path out

- waypoint W08, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done; "none of the checks hits it today" (task body). Only affects projects with an unbuilt .swift file beside built ones, a symlinked source dir or an in-project DerivedData.
- Action / reason: Reason for DECISIONS.md: none of the five apps or the checks hits the refusal (D-0164); it is loud, not silent. Lost: `gikh scan` on projects with in-tree DerivedData or symlinked sources is refused until the user passes only built paths.

### 0144 scan does not see initializers a property-wrapper attribute calls

- waypoint W08, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done. The cli's two ArgumentParser initializers are selected by hand (0139) and W09.0 passes, so the gap is not visible on the apps; a new wrapper attribute would not show as a `+` line.
- Action / reason: Reason for DECISIONS.md: the selection is complete for the five apps (W09.0); the gap only matters for choosing a selection for new programs. Lost: `gikh scan` under-reports library initializers called through property-wrapper attributes (needs a reviewed lock change of the W08 goldens to fix).

### 0146 Yiddish swiftdata app links: opaque-return wrappers emitted into the client

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Implemented and merged (D-0129); W09.1, W09d.7, W09e.7 pass (PROGRESS: every W09 check without screen passes); independent review is task 0170, done, review 28 "AGREE" on the anchors change (evidence/W09/review-28-0146-0151-0163.md; follow-ups 0180, 0181, 0182).
- Evidence to record: evidence = ["evidence/W09/0146-0155-impl-report.md","evidence/W09/review-28-0146-0151-0163.md","evidence/W09/0146-merged-checks.log"]
- Not verified: Did not open the logs

### 0147 W09d.11 on swiftdata: 58 source lines resolve differently

- waypoint W09, kind bug, status `open`; **class ALREADY-DONE**, confidence high
- Evidence today: Done by the chain 0147 diagnosis (evidence/W09/0147-0153-diagnosis-report.md: 104 artefacts, 18 real differences, same behaviour), lock changes P1-P4 (D-0124), tasks 0156-0158, and the reviewed known-differences list (task 0184, D-0168): W09d.11 passes with 1 line (scripts/examples/known-differences/swiftdata.txt: OPTIONAL .some).
- Evidence to record: evidence = ["evidence/W09/0147-0153-diagnosis-report.md","evidence/W09/0157-0158-W09d.11-head.log"]

### 0148 W09d.10 on swiftdata: report row for label `for`; fallback table in PROGRESS.md

- waypoint W09, kind bug, status `open`; **class ALREADY-DONE**, confidence high
- Evidence today: Done: PROGRESS.md has the `<!-- W09-fallbacks:begin -->` table (lines 178-186); D-0140 (reviewed lock change) makes the check count a keyword-table word used as a label; W09a.10..e.10 pass (PROGRESS 2026-12-15T12:05Z).
- Evidence to record: evidence = ["evidence/W09/0148-trial.log","evidence/W09/0148-fallbacks-table.log"]

### 0149 to-hybrid on Mode A .swift inputs converts with empty facts

- waypoint W09, kind bug, status `open`; **class ALREADY-DONE**, confidence high
- Evidence today: Settled by task 0213 (D-0163 item 5): a Mode A input is converted A→B then B→C and gives the whole facts of the Mode B text; documented in docs/b-to-c.md lines 1339-1346. Review evidence/W09/0213-review.md, report 0213-impl-report.md.
- Evidence to record: evidence = ["evidence/W09/0213-impl-report.md","evidence/W09/0213-review.md"]

### 0151 Compiler crashes on the Mode C of swiftui and charts (MandatoryInlining)

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Implemented and merged; review 28 (evidence/W09/review-28-0146-0151-0163.md, task 0170 done) covers it; W09b.7/.11/.12 and W09c.7/.11 pass (PROGRESS: W09b.12 and W09c.11 pass; every non-screen W09 check passes). Cause and matrix in evidence/W09/0151-impl-report.md, 0151-matrix.txt; new check W09.0b exists (scripts/checks/W09.0b.sh).
- Evidence to record: evidence = ["evidence/W09/0151-impl-report.md","evidence/W09/0151-merged-checks.log","evidence/W09/review-28-0146-0151-0163.md"]
- Not verified: Did not confirm which line of review 28 covers 0151 specifically

### 0155 Build plugin adds no implicit imports

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Implemented and merged (D-0129); W09.1 parts A and B and W09e.7 pass; review 28 agrees on typeImports/implicit imports (follow-ups 0180, 0181, 0182).
- Evidence to record: evidence = ["evidence/W09/0146-0155-impl-report.md","evidence/W09/review-28-0146-0151-0163.md"]

### 0156 Key-path literals in Mode C name the wrapper property

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence high
- Evidence today: Implemented (D-0135: key-path components of library members stay English); independent review is task 0177, done (evidence/W09/0177-review.md); W09.13 passes (PROGRESS). Residual items are tasks 0195, 0196, 0226, 0176.
- Evidence to record: evidence = ["evidence/W09/0156-impl-report.md","evidence/W09/0177-review.md","evidence/W09/0156-merged-checks.log"]

### 0159 Generator test: every redeclared default argument is the interface's text

- waypoint W09, kind test, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done (no test found; task 0162 and D-0168 cite the hole as known). Without it a wrong default is invisible to W09x.11 after lock change P3.
- Action / reason: One generator test over bibliotek/interfaces vs the generated modules, tests first; about 1 h; library-writer lane (Tests plus GikhCore Bibliotek*)
- Not verified: Did not search the Tests for an existing default-argument test

### 0160 W09x.11: remaining artefact rules (P5) and the last three cli lines (P6)

- waypoint W09, kind bug, status `open`; **class SUPERSEDED**, confidence medium
- Evidence today: P6 done: the known-differences files (scripts/examples/known-differences/{cli,charts,swiftdata,swiftui,viewer}.txt) and W09a.11, d.11, e.11 pass (PROGRESS 2026-12-16T11:25Z). P5 ("described, not written") was never written: the reviewed known-differences approach (D-0151, 0184) replaced it.
- Action / reason: Superseded by task 0184 / D-0168 (reviewed lists). Recommend `wontfix`, closed_reason: P6 done through D-0168, P5 not written because the lists cover its lines; evidence = ["evidence/W09/0157-0158-W09d.11-head.log"]
- Not verified: Whether the P5 lines (20) are all inside the current lists

### 0161 A→B gives Yiddish names that B→C does not know: type(of:), TaskPriority.background

- waypoint W09, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done: no mention of type(of in Sources/GikhCore/ModeCBuiltins.swift or the manifest; `background` has only SwiftUI and AppKit entries. A→B succeeds and the Mode C file does not compile (loud). `type(of:)` is an ordinary-program feature (D-0164 test: would block an ordinary program).
- Action / reason: For the two names: A→B leaves them English with a fallback report (tests first), about 1-2 h in AToBConverter/ABNames. The sweep "every name A→B can produce against what B→C resolves" is LARGE (about 4 h) and can be a separate task
- Not verified: Whether other tasks (0207 bare calls, 0204) already cover `type(of:)`

### 0162 W09x.11/.12 helpers get locked fixtures of planted differences

- waypoint W09, kind test, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done: review 27's 20 adversarial cases exist as evidence/W00/review-27/cases/ but are not locked fixtures with a test.
- Action / reason: Reason for DECISIONS.md: test hardening of a checking helper; the helper's behaviour was proven by review 27 and by scripts/examples/known_differences_selftest.py (W09.14 self-test passes). Lost: protection against a later helper edit hiding a real difference.
- Not verified: Whether W09.14's self-test already uses review 27's cases

### 0163 B→C: variadic fallback of 0140 ignores own initializers on a library type

- waypoint W09, kind bug, status `review`; **class SUPERSEDED**, confidence medium
- Evidence today: The merged rule (D-0126, 7e0039ee) was judged DISAGREE by review 28 and replaced: D-0133, D-0137 then D-0139 (the English-labelled twin). Everything remaining belongs to task 0183 (twin tests + implementation), which is a condition of w09-done.
- Action / reason: Superseded by task 0183 (D-0139). Recommend `done` together with 0183 (its criterion "an own initializer on a library type resolves as in Mode A or the conversion fails loudly" is the twin's), or `wontfix` citing D-0139 if the twin is deferred

### 0164 scan reports own types nested in an extension of a framework type as untranslated

- waypoint W09, kind bug, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Implemented and merged (D-0131); the three red tests (T0163 suite) are green: PROGRESS 2026-12-16T10:05Z "the suite has no failing test" (D-0167). The review-28 disagreement is about the own-initializer rule (task 0175/0183), not this scan fix.
- Evidence to record: evidence = ["evidence/W08/0163-impl-report.md","evidence/W09/review-28-0146-0151-0163.md"]
- Not verified: Did not open the T0163 test result log

### 0166 B→C: T.init(…) and module-qualified initializer call; label that is the keyword for

- waypoint W09, kind bug, status `open`; **class SUPERSEDED**, confidence low
- Evidence today: The call forms (bare callee only was covered) belong to the own-initializer rule that task 0183 (twin) replaces; the "label that comes out as the keyword `for`" note is a separate loud failure.
- Action / reason: Superseded by task 0183 (D-0139): re-run the listed forms (T.init, module-qualified, implicit .init, own alias) against the twin; anything still failing is added to docs/b-to-c.md limits. Recommend `done` after 0183
- Not verified: Whether the twin covers `for` as a label produced by A→B

### 0174 A member another English module adds to a library type is silently bypassed

- waypoint W09, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: D-0139 (the twin) decides this corner ends there: "a declaration in an English module the target imports (m5)" is a documented limit "to be written into docs/b-to-c.md with the implementation". docs/b-to-c.md does not mention it yet (grep "English module" finds nothing). The earlier D-entry reference to 0174 was withdrawn by D-0139.
- Action / reason: Documentation only: write the m5 limit (and probes m1-m5, evidence/W08/0171-probes/) into docs/b-to-c.md, then close wontfix citing D-0139. Better done with 0183's documentation
- Not verified: Whether 0183's implementation lane is meant to write that paragraph (then this merges into 0183)

### 0176 bridge --lexicon-check misses a drifted key-path-roots row

- waypoint W09, kind bug, status `open`; **class DEFER**, confidence high
- Evidence today: Not done. Documented as "inert, never wrong" (D-0135 choice 7; DECISIONS.md ~4569).
- Action / reason: Reason for DECISIONS.md: a drifted key-path-roots row is inert (never produces a wrong program), per D-0135. Lost: early notice when a Yiddish name in that table is changed.

### 0178 Two @Model classes plus an own initializer on ModelContainer crashes at run time in Mode C

- waypoint W09, kind bug, status `open`; **class LARGE**, confidence medium
- Evidence today: Not done: no decision or evidence beyond the probe (evidence/W08/0172-probes/r4). Runtime crash (NSUnknownKeyException on a Yiddish class name), "loud, not understood". Body says a condition of w09-done at least as far as the cause is known. Related to task 0214 (SwiftData @Model with a Yiddish name crashes at run time) and 0227 (Model macro).
- Action / reason: Size M (2-4 h): reduce, find the cause (likely the Yiddish class name reaching SwiftData's runtime lookup), then fix or document as a limit with 0214. Do together with 0214 (same crash family)
- Not verified: Did not rerun probe r4

### 0179 Double(n) in an own extension of Date does not compile in Mode C

- waypoint W09, kind bug, status `open`; **class SMALL**, confidence low
- Evidence today: Not done (no D-entry, no test). Loud. Likely the same class as task 0207 (library members without a wrapper written in Yiddish and refused).
- Action / reason: Reduce and decide: document as a limit or fold into 0207; about 1 h
- Not verified: Whether 0207's fix covers it

### 0180 Own re-exporting module gets no anchors and fails at link

- waypoint W09, kind bug, status `open`; **class DEFER**, confidence high
- Evidence today: Not done. "No silent case found; the link error is obscure" (review 28 F7).
- Action / reason: Reason for DECISIONS.md: D-0164; loud, only when a target reaches tag/task through its own re-exporting module, which no app does. Lost: a clear message in that setup.

### 0181 A Foundation-only English program sees CGPoint.x as Double, its Mode C as CGFloat

- waypoint W09, kind bug, status `open`; **class LARGE**, confidence medium
- Evidence today: Not done; the body calls it a condition of w09-done (silent: overload choice can differ). Same family as task 0221 (a CGPoint built from CGFloat values goes through the Double wrapper; results bit-identical) and the CGFLOAT-DOUBLE known differences in scripts/examples/known-differences/swiftui.txt. No probes recorded.
- Action / reason: Size M (3-4 h): probes that show when the meaning differs, then fix (a CGFloat wrapper, see 0221), refuse, or record a documented limit as a decision. Do together with 0221
- Not verified: Whether any program of the five apps is Foundation-only in this sense (the viewer?)

### 0182 18 mutations of the anchors/typeImports changes survive the locked tests

- waypoint W09, kind bug, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done (review 28's mutation table is in evidence/W09/review-28-0146-0151-0163.md).
- Action / reason: Reason for DECISIONS.md: test hardening; the behaviour is proven by W09.1 and by all five apps building (D-0164). Lost: mutation resistance of the anchors and typeImports code.

### 0183 Evaluate an English-labelled twin beside every extension initializer with a variadic entry

- waypoint W09, kind bug, status `open`; **class LARGE**, confidence high
- Evidence today: Evaluation done and the twin chosen (D-0139, evidence/W08/0183-twin-report.md, 0183-table.md: 82 of 108 rows right, 4 silent). Not done: held tests, implementation (twin on the declaration's line, `T.self.init`/`(T)(…)` forms, `#error` for an own variadic initializer), the limits written to docs/b-to-c.md, independent review. The report ends "VERDICT: NOT DONE"; no held tests exist (Tests/ has none; .worktrees/t0183 holds none). It supersedes tasks 0137, 0163, 0166 and carries 0174. Condition of w09-done.
- Action / reason: Size L (a full day): tests lane (about 20-40 tests) then implementer (Sources/GikhCore ModeC*.swift, B→C) then one independent review (D-0164: one round) and docs/b-to-c.md. Highest-value open item for correctness of Mode C

### 0185 Resolution parity at zero: every known-differences list is empty

- waypoint W11, kind test, status `open`; **class DEFER**, confidence high
- Evidence today: Backlog, "not a condition of W09" (task body); known-differences files hold 8+21+42+57+109 lines (scripts/examples/known-differences/*.txt, mostly comments and entries). docs/w11-plan.md line 127: "not W11 (0185 is the user's long-term goal)".
- Action / reason: Reason for DECISIONS.md: the user accepted a reviewed known-differences list as the pass criterion (D-0151); zero is the long-term goal. Lost: the known differences stay listed, each with its reviewed reason.

### 0186 Ligatures װ ײ ױ official everywhere (D-0141)

- waypoint W09, kind feature, status `open`; **class ALREADY-DONE**, confidence medium
- Evidence today: Done by the spelling pass (D-0153: ligatures and YIVO pointing; reviewed by evidence/W09/0186-review.md, VERDICT APPROVE WITH CHANGES, changes made). Canonical carries the ligature (lexicon/canonical.yaml has 9 matching lines), tests T0186_KeywordTwoLetterForms.swift pass. Residual finding (mixed ligature plus digraph) is its own task 0198.
- Evidence to record: evidence = ["evidence/W09/0186-spelling-report.md","evidence/W09/0186-review.md"]
- Not verified: Did not check that canonical's pinned SHA-256 was updated everywhere the task demands (D-0153 lists the changed paths)

### 0187 Full YIVO pointing is the rule (D-0142)

- waypoint W09, kind translation, status `open`; **class ALREADY-DONE**, confidence medium
- Evidence today: Done by the same pass (D-0153): docs/lexicon-format.md line 248 states the new rule ("this replaces pointing only where needed"); T0187_LexiconSpelling.swift pins the unpointed פ and the forbidden pointed forms. Residual (missing vocalic vov/khirik-yud) is task 0200.
- Evidence to record: evidence = ["evidence/W09/0186-spelling-report.md","evidence/W09/0186-review.md"]
- Not verified: gikh-design_5.md spelling rule 1 (to change only on the user's word) was not checked

### 0188 The name ביבליאָטעק removed where it can be (D-0143)

- waypoint W09, kind chore, status `open`; **class NEEDS-USER**, confidence medium
- Evidence today: Not started; the task says "noted only; not to be started before the user says so". DECISIONS.md 5564: "the umbrella product stays, undocumented, until task 0188". Package.swift still holds the name (16 hits).
- Action / reason: The user must say when. Touches Package.swift, Sources/ביבליאָטעק, five project.yml, generator header, docs, canonical entry (user's file), goldens (lock changes). Size L. DEFER alternative: reason "release works with the umbrella product undocumented; renaming five apps' imports late is risk without a user-visible gain"; lost: the name stays in places a coder can see it

### 0190 More candidate words for `default` and `init`

- waypoint W09, kind translation, status `open`; **class SMALL**, confidence high
- Evidence today: Not done: lexicon/candidates.yaml still holds only the original three candidates for each (default: געװײנטלעך, סטאַנדאַרט, דעפֿאָלט; init: three). The user picks; agents only add candidates.
- Action / reason: Translation lane: add candidates with origin/register/reason and a short table for the user (not canonical); then it waits for the user's pick. Also ask which keyword "heter" meant (guard is already היתר, D-0145)

### 0191 Backlog: flip the slashes of regex literals too (B1 option 4)

- waypoint W11, kind feature, status `open`; **class DEFER**, confidence high
- Evidence today: Explicit backlog by the user's ruling (D-0147): the extended form stays the rule; "not a condition of any waypoint". Two regex literals in the five apps, both extended.
- Action / reason: Reason for DECISIONS.md: the user ruled (D-0147 item 1) that `#/…/#` stays the rule now. Lost: bare `/…/` regex literals cannot be written in Mode B.

### 0192 Release phase after W09: package Gikh; fresh session installs it and builds the five apps

- waypoint W10, kind feature, status `open`; **class NEEDS-USER**, confidence medium
- Evidence today: Mostly done under WR (D-0149, D-0150, D-0163): docs/release.md, Homebrew formula, trimmed release repository, acceptance run of 2026-12-15 built the five programs (evidence/WR/report.md, evidence/WR/review.md, evidence/WR/acceptance/); WR.1-WR.7 pass. Open per PROGRESS: screenshots (screen) and publishing, which "waits for the user: a license".
- Action / reason: Publishing and the license are the user's. Screenshots of the acceptance run need the screen. Then close with evidence = ["evidence/WR/report.md","evidence/WR/review.md"] and a note that publication is by the user
- Not verified: Did not read evidence/WR/report.md in full

### 0195 Key-path rule: tests for what 17 surviving mutations show untested

- waypoint W09, kind test, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done (review evidence/W09/0177-review.md F3).
- Action / reason: Reason for DECISIONS.md: test hardening of a rule whose behaviour is pinned by T0156/T0169 suites and W09.13 (D-0164). Lost: mutation resistance of the key-path rule.

### 0196 Key-path rule: does limit 2 of docs 4.17 refuse, or silently mean the library's member?

- waypoint W09, kind bug, status `open`; **class SMALL**, confidence low
- Evidence today: Open question of the 0177 review (F4): no probe recorded. Silent-difference candidate, unlike most.
- Action / reason: Write one program that reaches the case, run English against Mode C, then make the document say what is true (docs/b-to-c.md §4.17); about 1 h. Fold into 0226 if that is taken

### 0198 A word mixing a ligature with a two-letter digraph is neither rewritten by fmt nor reported by verify

- waypoint W09, kind bug, status `open`; **class LARGE**, confidence medium
- Evidence today: Not done. 41 lexicon words have two digraphs; mixed form is an ordinary name and four keywords (inout, rethrows, default, discard) silently become names. Review evidence/W09/0186-review.md names it.
- Action / reason: Size S-M (2-3 h): held tests first, then fmt/verify normalisation without a variant per combination (Orthography.swift, VariantRewriter.swift, ModeBFormatter.swift); lock-adjacent (spelling tests). Spelling lane

### 0199 A test pins the canonical words the user ruled (guard is heter)

- waypoint W09, kind test, status `open`; **class SMALL**, confidence high
- Evidence today: Not done: only the staleness check W06.6 notices a reverted word.
- Action / reason: One test over lexicon/canonical.yaml's ruled words (guard, the six ligature words); about 30 min

### 0200 The lexicon read against YIVO for a missing vocalic vov or khirik-yud

- waypoint W09, kind translation, status `open`; **class DEFER**, confidence high
- Evidence today: Not done (about 2,100 spellings to read). Findings are for the user; non-canonical tiers may be corrected by agents.
- Action / reason: Reason for DECISIONS.md: translation review never blocks implementation (CLAUDE.md rule); the words are placeholders under C4-C13 until the user reviews them. Lost: some non-canonical spellings may lack a vocalic point YIVO writes.

### 0201 Regenerate everything generated from the SDK against macOS SDK 27.3

- waypoint W09, kind chore, status `review`; **class ALREADY-DONE**, confidence medium
- Evidence today: Done: report evidence/W09/0201-sdk-report.md traces each failing check to its cause; locked inputs regenerated through D-0155 (reviewed lock change); the checks W07.1, W07.9, W08.1, W08.4, W09a.10-e.10 pass again (PROGRESS 2026-12-15T12:05Z, 12:10Z); the suite has no failing test (D-0167). evidence/W09/2026-12-15-full-check-run.txt is the full run.
- Evidence to record: evidence = ["evidence/W09/0201-sdk-report.md","evidence/W09/2026-12-15-full-check-run.txt"]
- Not verified: Did not reread the full-check-run file for each named check

### 0202 gikh bridge --generate accepts an unknown option and writes the library

- waypoint W09, kind bug, status `open`; **class SMALL**, confidence high
- Evidence today: Not done: scripts/checks/W08.4.sh:60 still runs `bridge --generate --no-such-option` as a probe, whose accepted behaviour rewrites the wrapper library in the tree (D-0155 notes it was committed unreviewed). No D-entry closes it.
- Action / reason: Refuse unknown options in Sources/gikh/BridgeCommand.swift (usage error, exit 64, writes nothing), one test first; W08.4 only fails on "unimplemented"/exit >= 128 so it still passes. About 30-45 min

### 0203 Check W09x.10 runs before W09x.7 and compares against a stale build

- waypoint W09, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done (needs a reviewed lock change of the check or the order in scripts/check.sh).
- Action / reason: Make .10 refuse a build older than the sources, or reorder; one reviewed lock change, about 1 h plus review. Risk: a false pass of the fallback counts

### 0207 Library members without a wrapper beyond 0204: bare calls, base names with lexicon words, self.init

- waypoint W09, kind bug, status `open`; **class LARGE**, confidence medium
- Evidence today: "Not started" (D-0159). All loud (compile errors), from evidence/W09/0204-tests-report.md. `type(of:)` also appears in 0161; `self.init` in 0137.
- Action / reason: Size L (6-8 h): held tests, B→C/A→B rule (a library member without a wrapper must stay English or be reported), one review round. Library-wide ordinary-program correctness; do with 0161

### 0209 Commands given a lexicon directory use that lexicon's spelling facts

- waypoint W09, kind feature, status `open`; **class DEFER**, confidence medium
- Evidence today: Second criterion met: the limit is stated in docs/a-to-b.md lines 514-523 ("A --lexicon gives words, not spelling facts, known limit, tasks 0189 and 0206"). First (fmt/verify/compile/plugin accept the directory) not done; "Not started".
- Action / reason: Reason for DECISIONS.md: the limit is documented (docs/a-to-b.md §8) and the five apps use the project dictionary path, not --lexicon dirs. Lost: a command can refuse what another wrote when a custom lexicon directory is used.

### 0214 Names Swift needs in English are translated: custom main, CodingKeys, ArgumentParser option names, SwiftData model names

- waypoint W10, kind bug, status `open`; **class LARGE**, confidence high
- Evidence today: Not done (D-0163; reproductions in evidence/WR/review.md): a custom `main`, a custom `CodingKeys` and an ArgumentParser option name become Yiddish silently ignored or changed, and a SwiftData @Model with a Yiddish name crashes at run time. D-0172 item 5: schedule after W11's tag because it adds English to Mode C.
- Action / reason: Size L (1 day): decisions first (how each is written in Mode B, which must stay Yiddish), tests, implementation, review. Silent for ordinary programs (CodingKeys), so highest after 0183/0131. Related: 0178, 0227

### 0216 English .swift calling a Gikh-written declaration by its English name silently reaches a library member

- waypoint W11, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not decided (D-0164 item 5): sized in evidence/W09/0213-review.md F1 and 0213-impl-report.md probe G3. Only mixed English-.swift plus .gikh targets.
- Action / reason: Decide a diagnostic or a documented limit (docs/b-to-c.md), one paragraph and possibly one warning; about 1 h. Silent, so at least the limit text is needed

### 0217 Follow-ups of the last review of part 2 of the spelling pass

- waypoint W11, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done (findings F2-F7 of evidence/W09/0212-review.md): fmt on an unreadable file, `lexicon --add` writing a refused entry, stale comments and docs/fmt-and-verify.md saying the build refuses a non-final last letter (it does not, D-0162/D-0164 item 4), docs on to-hybrid.
- Action / reason: Docs and two small fixes in the fmt/lexicon commands; about 1-2 h; one lane with 0209/0133 (the spelling and fmt files: ModeBFormatter.swift, LexiconEditing.swift, docs/fmt-and-verify.md)
- Not verified: Did not check whether docs/fmt-and-verify.md was corrected already

### 0218 Tests that pin the facts of plain .swift sources on the plugin path

- waypoint W11, kind test, status `open`; **class DEFER**, confidence medium
- Evidence today: Not done (review 0213 F2, F4, F5; mutants M1, M2, M4, M7, M8, M10, M11 unkilled).
- Action / reason: Reason for DECISIONS.md: test hardening (D-0164); the plugin path with .swift files is exercised by the release acceptance run and W09.1. Lost: regression detection if the plugin stops handing .swift files to the facts step.

### 0219 Statics through a concrete type reach the protocol's member; two gaps of W07.8

- waypoint W11, kind bug, status `open`; **class LARGE**, confidence medium
- Evidence today: Not done (notes N1-N3 of evidence/W09/0158-review.md, D-0167 item 4). Resolution parity, not English names (docs/w11-plan.md line 127: "not W11").
- Action / reason: Size M (3-5 h): generator wraps the concrete types' own statics (as Color.yellow already is), then a reviewed lock change of W07.8 for the viaProtocol form; library-writer lane after 0227. Candidate DEFER: lost is `.bar` on Material and `.secondary` on HierarchicalShapeStyle resolving to the protocol's member (same behaviour today per review)
- Not verified: Whether any shipped example uses those forms (review says apps are unaffected)

### 0220 ArgumentHelp has no wrapper; to-yiddish writes a name the library lacks and reports none left English

- waypoint W10, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done (found by lane t0154 on 2026-12-16). `@Argument(help: ArgumentHelp(…, discussion:))` fails to build in Yiddish; to-yiddish reports "0 names stay English" for a file it wrote a missing Yiddish name into (a silent trap).
- Action / reason: Select ArgumentHelp and its init in bibliotek/selection.yaml and regenerate (library writer, regeneration is lock-adjacent: W07/W08 goldens may move), and make to-yiddish report a name its library lacks; 1-2 h. The report half is the important half
- Not verified: Whether regeneration moves locked goldens (then a lock change is needed: more than 1 h)

### 0221 A CGPoint built from CGFloat values goes through the Double wrapper

- waypoint W11, kind bug, status `open`; **class LARGE**, confidence medium
- Evidence today: Not done. Results bit-identical (evidence/W09/0184-report.md R3); three CGFLOAT-DOUBLE entries stand in scripts/examples/known-differences/swiftui.txt.
- Action / reason: Size M (2-4 h): generator emits CGFloat wrappers of CGPoint/CGSize/CGRect inits, regenerate, reviewed lock change removing three list entries. Do with 0181; library-writer lane

### 0223 Make the viewer original's W10 edits in one change and renew everything that pins the original

- waypoint W10, kind feature, status `open`; **class NEEDS-SCREEN**, confidence high
- Evidence today: Not done; blocked by 0224 (the GUI run) and the screen: rebuild and relaunch the English original, renew W08.1 goldens, mode-a.sha256, W09e.2 evidence (GUI), CHECKLIST lines, known-differences, one lock change with one review. W10.3 needs a colour change (ΔE 15.4/16.5 against 20) and the `#אױב` case in Harness/main.swift (from task 0222).
- Action / reason: GUI queue then one lock change; size M-L (3-5 h with review). After 0224

### 0224 First GUI run of W10.1-W10.5 and W09e.8, W09e.9: tune, fix W09e.9 row 4, lock the W10 files

- waypoint W10, kind test, status `open`; **class NEEDS-SCREEN**, confidence high
- Evidence today: Not done; needs the unlocked screen and the user at the screen for W10.1 (assisted, Q-A). evidence/W10/ holds only 0222 files.
- Action / reason: GUI queue (orchestrator); then lock the W10 files with the tuning in one review

### 0225 W10 final run: W10.1-W10.6 on one head, evidence, review, tag

- waypoint W10, kind chore, status `open`; **class NEEDS-SCREEN**, confidence high
- Evidence today: Not done; depends on 0222 (done), 0223, 0224. PROGRESS: W10 0 of 6 checks pass.
- Action / reason: GUI queue and an independent reviewer who looks at every screenshot; tag w10-done

### 0226 Key paths that name a wrapper: decide the root from the index store of a first Mode C build

- waypoint W09, kind feature, status `open`; **class LARGE**, confidence medium
- Evidence today: Not started: a design question (where the pass runs, builds without an index store, C→B round trip). Today such components are reported by `gikh to-hybrid --key-path-report` and the charts line is listed under KEYPATH-AS-FUNCTION (D-0171). D-0172 item 5 puts it after W11's tag (it adds English).
- Action / reason: Size L (1 day or more): design entry first, then tests, then a second pass in gikh compile/app builds. Required by 0232 only. DEFER alternative: reason "reported by --key-path-report and guarded by W09x.11's KEYPATH-AS-FUNCTION kind (D-0171); apps pass"; lost: a key path on a wrapper may mean the wrapper's property where the original is stored

### 0227 Yiddish macro declarations for State, Observable, Model, Query, Predicate in the library

- waypoint W11, kind feature, status `open`; **class LARGE**, confidence high
- Evidence today: In progress: tests-first lane t0227-tests running (PROGRESS "Running right now"); plan docs/w11-plan.md §4, spike evidence/W11/spikes/. No code yet. Cuts 214 English names to about 155. Gate: W09x.9 on @State needs the screen before merge (D-0172 item 7).
- Action / reason: Size L (6-10 h): tests locked, generator feature (the one library writer), reviewed lock changes for moved goldens, one review round. Then 0098/0100 close wontfix, 0230. Blocked on the screen for the final merge

### 0228 Wontfix evidence for fallbacks the compiler forbids

- waypoint W11, kind chore, status `open`; **class ALREADY-DONE**, confidence medium
- Evidence today: Done: for 0059, 0060, 0092, 0093, 0094, 0095, 0099, 0107, 0127, 0128, 0129 evidence/W11/wontfix/<id>/ holds repro.swift and compiler.txt (except 0099, 0168 which carry run.txt/behaviour.txt) and every one of those tasks is already status wontfix; the report is evidence/W11/0228-report.md.
- Evidence to record: evidence = ["evidence/W11/0228-report.md","evidence/W11/wontfix/README.md"]
- Not verified: Did not open each compiler.txt for an `error:` line (W11.1 check does)

### 0229 Wontfix evidence for fallbacks Yiddish would silently change

- waypoint W11, kind chore, status `open`; **class SMALL**, confidence high
- Evidence today: Evidence written (evidence/W11/0229-report.md; 0168 and 0099 already wontfix under D-0175; evidence/W11/wontfix/0098, 0100 hold repro/expansion/run files). Left: the step "set 0098 and 0100 to wontfix and run W11.1", which depends on 0227 (the four macros are 0227's).
- Action / reason: After 0227: set 0098, 0100 wontfix (closed_reason citing D-0172 item 3 and the files named in those tasks), run W11.1; 15 minutes

### 0230 Close W11: tasks with nothing left done, after-reports, PROGRESS table, W11.1-W11.3 run

- waypoint W11, kind chore, status `open`; **class SMALL**, confidence high
- Evidence today: Not done; depends on 0227, 0228, 0229. Needs evidence/W11/0096-missing-words.txt, 0097-foreach-range.txt, 0103-keyword-word.txt and evidence/W11/after/<app>/fallbacks.tsv (none exist), and W11.3 needs a full run including the GUI checks.
- Action / reason: After 0227 merges: about 1-2 h of scripted runs; W11.3 reads a full-run log with the screen unlocked (a missing screen is never a pass, D-0172 Q6). Closes 0096, 0097, 0103 done

### 0231 Generator: deprecated getters, a record of dropped setters, one Clang item per module

- waypoint W12, kind bug, status `open`; **class SMALL**, confidence medium
- Evidence today: Not done (findings F1-F3 of evidence/W10/0222-review.md, D-0174 item 5).
- Action / reason: Comment and docs/bibliotek-generator.md §7.3 sentence; record dropped setters in the manifest/--coverage; refuse a duplicate Clang item (BibliotekConfigLoader); library-writer lane, about 1-2 h, may move goldens

### 0232 Generated key-path and selector constants: a library static per member and a B→C rewrite

- waypoint W12, kind feature, status `open`; **class DEFER**, confidence high
- Evidence today: "Not started". Depends on 0226. Needs a design decision (D-entry) on whether the design allows non-rename library statics, which is for the user (design is the user's). Sketches exist in evidence/W11/wontfix/0168/ and 0099/.
- Action / reason: Reason for DECISIONS.md: tasks 0168 and 0099 were closed wontfix on behaviour proofs (D-0175); a library static per member is new library surface, not a rename, and the design does not yet allow it. Lost: 14 key-path English names stay in the apps and the key-path positions stay guarded

