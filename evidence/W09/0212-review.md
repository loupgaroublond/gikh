# Independent review: spelling pass part 2, rounds 0210 and 0212, and fitness to merge

Reviewer lane rev-0212, 2026-12-15, jj workspace `.worktrees/rev-0212` on `ssvxouusknkx`
(`59a6d830`). Part 2 = `8562d619..@-`. Earlier reviews (`0189-review.md`, `0206-review.md`) are
not repeated. Scratch outside the repository (`<scratch>` below), deleted at the end.

Status: done.

## 0. Findings, most severe first

### F1 (high as found; decided by the orchestrator, does not block): `fmt` still joins two names that differ only in the last letter when one or both are only used: the withdrawn rule lives on in `acceptedByTheBuild`

Ruling (a) makes `נעצ` and `נעץ` two names to the build; D-0158 item 2 ("`fmt` never joins two
names") stands; D-0160 item 3 / ruling (c) counts two spellings as two names when "both are
declared, or both are spellings the build accepts". The code's notion of "the build accepts"
was not updated by task 0212: `ModeBFormatter.fileNames` (`Sources/GikhCore/ModeBFormatter.swift`
lines 259-265, the `accepted` expression, and the doc comment of `NameSpelling.acceptedByTheBuild`,
"final letters right: the build takes it as typed") still treats a word whose last letter `fmt`
would rewrite as one the build refuses. After the removal the build takes every such spelling,
so under the rule as written both spellings below are "spellings the build accepts" and `fmt`
should refuse; it does not.

Runs (tool at `@-`):

- One file, both spellings only used: `דרוקן(נעץ, נעצ)` → `gikh fmt f.gikh` exit 0, the file
  becomes `דרוקן(נעץ, נעץ)`, nothing said.
- The same shape with a recorded variant instead of the last letter: `דרוקן(װערט, ווערט)` →
  exit 1, "formatting would join two names", file unchanged. So the two kinds of spelling
  difference that the build now treats alike are treated differently by `fmt`.
- A program: `src/decl.gikh` declares `לאָז נעץ = 1` and `לאָז נעצ = 2`; `src/main.gikh` is
  `דרוקן(נעץ, נעצ)`. `gikh compile src` → prints `1 2`. `gikh fmt src/main.gikh` → exit 0, no
  line; `gikh compile src` again → prints `1 1`. (`gikh fmt src`, both files in one call, refuses
  correctly, exit 1, both places named.) The separate-call case is the limit D-0160 item 3
  accepted, but the reason the file was rewritten at all is the one-file rule above, which
  refuses the recorded-variant twin of the same program.

The held test `T0210_5.control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared` pins
today's behaviour, including the row "both only used" → put right, exit 0 (its own comment says
whether the rule stays "is open; see the report of task 0212"; the tests lane raised it as open
question 1). The docs repeat it (`docs/fmt-and-verify.md` lines 439-442, "a last letter not in
final form … is the same name typed carelessly. It is put right as before"). This needs a
recorded decision before the suites are locked: either (i) under ruling (a) a non-final spelling
is a spelling the build accepts, so `fmt` refuses whenever both spellings occur in the call's
files (the `accepted` expression drops its final-letter clause; the tests lane corrects m11's
rows; `fmt` then refuses some careless typings it used to fix), or (ii) the current rule is kept
on purpose and D-0160 item 3 / the docs say that a final-letter difference counts only when both
are declared, with the silent `1 1` above recorded as an accepted limit. Locking `T0210_5` as it
stands decides (ii) without anyone deciding it.

### F2 (medium; follows as a task): a `fmt` call with an unreadable or unlexable file writes the other files, and that file's names take no part in the no-join rule

`fmtCommand` (`Sources/gikh/FormatCommands.swift` 89-130) skips a file it cannot read or lex
(`failed = true; continue`), compares the names of the rest, and writes the rest. Run:
`e1.gikh` = `לאָז נעצ = 2` plus a line with an unterminated string; `e2.gikh` = `לאָז נעץ = 1`,
`דרוקן(נעצ)`. `gikh fmt e1.gikh e2.gikh` → exit 1 with only the lexer error of e1, and e2 is
rewritten to `דרוקן(נעץ)` without a word. Without the error in e1 the same call refuses (both
declared, two files) and writes nothing. Ruling (c) says the files of one call are one program;
a call that cannot see all of its program should write nothing (exit 1). Also: an unreadable
file (`chmod 000`) is reported as "not valid UTF-8" (wrong message; older than part 2).

### F3 (medium): `gikh lexicon --add` writes the dictionary entry ruling (d) refuses

With a lexicon holding the compound `blipzork` → `זאָרק־בליפּ` (scratch copy of `lexicon/`, three
added suggested entries), `gikh lexicon --add M.zorkBlip זאָרק־בליפּ --project pq` → exit 0,
"added M.zorkBlip = זאָרק־בליפּ to pq/לעקסיקאן.yaml". Every later `--project` command on that
directory then fails with the ruling-(d) error. The tool should refuse at `--add` with the same
line.

### F4 (low): the ruling-(d) error does not say what to do; old files stay convertible only without `--project`

The line is `<dictionary>:3: error: "zorkBlip" is written זאָרק־בליפּ, which holds a compound
entry of the lexicon and reads back as "blipzork"`; it names neither the remedy (rename or remove
the entry) nor that nothing was written. A Mode B file the tool at `7b1caf77` wrote with that
dictionary (warning, exit 0; the program already printed the joined value) is refused by the
current `to-english --project` and `to-hybrid --project` (exit 1); `to-english` without
`--project` and `compile` still accept it. Not stranded, but the message should say how out.

### F5 (low): docs say `to-hybrid` requires build form; it does not

Task 0212 changed `docs/fmt-and-verify.md` line 59 to "What `gikh transpile-for-build` (the
build plugin), `gikh compile` and `gikh to-hybrid` require". `to-hybrid` calls no build-form
check: a file with its markers stripped, or with the presentation form U+FB2E in a name, gives
`to-hybrid` exit 0 while `transpile-for-build` and `compile` exit 1 ("this file is not in gikh
fmt form"). The same at `8562d619`, so only the sentence is new. Either drop `to-hybrid` from
the sentence or make it check.

### F6 (low): the implementer's report misstates A→B (section 1)

No regression: the claim comes from a run without `--project`/`--module`. Correct the sentence
in `evidence/W09/0212-impl-report.md`.

### F7 (low): partial writes on a write error

A write that fails (read-only directory) after other files were written leaves those written:
`gikh fmt a1.gikh sub/a3.gikh a2.gikh` with `sub/` mode 555 → a1 and a2 formatted, a3 not,
exit 1, one line "cannot write the file". Reported, so not silent; the "no file was changed"
promise is only about joins. A read-only file in a writable directory is replaced (atomic
write), exit 0, mode kept. Worth one sentence in §3.5a.

## 1. The reported A→B regression (point 1): not a regression

**Finding: the tool reproduces all five apps' committed `.gikh` files byte for byte, at
`8562d619` and at every stage of part 2. The implementer's run omitted `--project`/`--module`.**

The command the checks use (`scripts/examples/check-3.sh`, part 3b, called by
`scripts/checks/W09{a..e}.3.sh`): `gikh to-yiddish <ModeA>/<part> -o <out> --project <copy of
Examples/<app>/לעקסיקאן.yaml> --module <Module>`, then `gikh fmt <out>`, then `cmp` of every
file with `Examples/<app>/<part>`, and the dictionary copy must be unchanged. I ran exactly that
(script in scratch), from `.mode-a/<app>/Sources` (and `Harness/` for the viewer), with tools
built in scratch from `git archive` of each stage:

| Tool | cli | swiftui | charts | swiftdata | viewer Sources | viewer Harness |
|---|---|---|---|---|---|---|
| `8562d619` (base) | 0 | 0 | 0 | 0 | 0 | 0 |
| `e13eb355` (0189 impl) | 0 | 0 | 0 | 0 | 0 | 0 |
| `7b1caf77` (0206 impl) | 0 | 0 | 0 | 0 | 0 | 0 |
| `f3664049` (0210 impl, `wvnvnxmx`) | 0 | 0 | 0 | 0 | 0 | 0 |
| `59a6d830` (0212 impl, `@-`) | 0 | 0 | 0 | 0 | 0 | 0 |

(cells: lines of `diff -r` against `Examples/<app>/<part>`; every `to-yiddish` and `fmt` exit 0;
every summary "0 names stay English"; the dictionary copies of charts, swiftdata and viewer
unchanged; cli and swiftui have no dictionary.)

Where the report's claim comes from: the implementer's transcript shows the command
`$G to-yiddish $M/$a/Sources -o $S/yi-$a` with no `--project` and no `--module`, and
`diff -r … | head -5`, which shows the first changed line only. Without the project dictionary
the hand-chosen names of the three apps that have one (charts `WeatherReading`/`reading`,
swiftdata `ReadingStatus`/`reading`, viewer `openSelection()`) are not applied: `reading` has two
senses and stays English with a warning. The full differences are 60, 22 and 8 diff lines, not
one each, and the tools at `8562d619` and `@-` give identical output and identical standard error
for that command. Nothing to bisect; no rule (B5, the compound-collision rule) is involved; the
committed `.gikh` and the tool agree. The report's sentence in `0212-impl-report.md` ("charts,
swiftdata, viewer differ at one line each") is wrong and should be corrected or annotated.

Side observation (not part 2): the main checkout's `.mode-a/charts/לעקסיקאן.yaml` and
`.mode-a/viewer/לעקסיקאן.yaml` still have the pre-spelling-pass spellings (`וו`, `וי` instead of
the ligatures) and `to-yiddish --project` with them fails ("the word וועטער is not in the
lexicon"). The checks copy `Examples/<app>/לעקסיקאן.yaml`, so no check is affected; `.mode-a` is
not in the repository.

## 2. Ruling (a) after the removal

**Remnants.** `rg` over `Sources/` and `docs/` for `firstWordNotInFinalForm`, `WordNotInFinalForm`,
"not in its official form", "official last letter", "the build refuses": no code and no message
of the withdrawn check is left. Left over in meaning (not in name):

- `ModeBFormatter.NameSpelling.acceptedByTheBuild` and the `accepted` expression in
  `fileNames` (F1): the withdrawn rule's notion of "accepted" still drives `fmt`'s join rule.
- `ModeBFormatter.swift` doc comment of `joinedNames(in:)` and `docs/fmt-and-verify.md`
  lines 434-442: "both are spellings the build accepts (they differ by a recorded variant
  only)" and "a last letter not in final form … is the same name typed carelessly": true of the
  code, no longer of the build (F1).
- `docs/fmt-and-verify.md` line 59 adds `to-hybrid` to the build-form commands (F5).
- `docs/fmt-and-verify.md` §7.1 and §3.5 (lines 399-401) state the ruling correctly.
- `ModeBFormatter.swift:284` lists "a last letter not in final form" among what `fmt` puts
  right: true of `fmt`.

**What the build still refuses or alters for spelling** (listed, not judged). Probed with
`לאָז באַגקע = 1 / דרוקן(באַגקע)` in fmt form and one change each; the same results with the tool
at `8562d619`:

| Input | `transpile-for-build` | `compile` | `to-hybrid` | What it is |
|---|---|---|---|---|
| control | 0 | 0, prints 1 | 0 | |
| U+200B, U+200C or U+200E inside the name | 1 "invisible character U+200B is not allowed in code" | 1 | 1 | the lexer's ban on invisible format characters in code (D-0146; `T0189_5.control_theBuildStillRefusesTheFile`, locked `W05_6`) |
| presentation form U+FB2E for אַ in the name | 1 "this file is not in gikh fmt form" | 1 | **0** | build form = `fmt` with no spelling table, which decomposes presentation forms (normalization) |
| bidi markers stripped | 1 "not in gikh fmt form" | 1 | **0** | build form requires the markers (the user's "any .gikh file that is not wrapped in a RTL marker is invalid") |
| mark order of a pointed letter (not probed; part of normalization, same path as the presentation form) | 1 by construction | 1 | 0 by the same path | normalization |
| two letters for a ligature (`וו` for `װ`), unrecorded or recorded | 0 | 0, prints 1 | 0 | not checked (Q2: build form has no spelling table) |
| final letter in the middle of a word (`באַךקע`) | 0 | 0 | 0 | not checked |
| bare last letter (`באַגקמ`) | 0 | 0 | 0 | ruling (a) |

Nothing in the build alters a name's spelling: Mode C keeps every name as typed (checked below).

**Two-names program** (Mode A with placeholders through `to-yiddish`, the placeholders replaced
by `נעץ` and `נעצ` after `fmt`): a function with labels `נעץ:` and `נעצ:`, `לאָז נעץ = 1`,
`` לאָז `נעצ` = 2 ``, a struct with members `נעץ` and `נעצ`, and
`דרוקן(נעץ, נעצ, "/(נעץ)-/(`נעצ`)", aaq(נעץ: נעץ, נעצ: נעצ), ccc.נעץ, ccc.נעצ)`.
`gikh compile` exit 0, the program prints `1 2 1-2 12 3 4` (two values everywhere);
`to-hybrid` and `transpile-for-build` exit 0 and Mode C keeps both spellings in every place
(labels, backticks, interpolation, members). After `#`: `לאָז נעץ = #נעצ(1)` →
`transpile-for-build` and `to-hybrid` exit 0, Mode C `let נעץ = #נעצ(1)` (not compiled: no such
macro). `fmt` of the program refuses (both declared), exit 1, both places; `verify` reports
every `נעצ`.

## 3. Ruling (c): one `fmt` call

Read: `fmtCommand` formats every readable file, then `joinedNames(in:)` over all results, then
writes. Probes (three small files in fmt-able raw form, unless said):

| Case | Result |
|---|---|
| join in the last file of four | exit 1, both places, "no file was changed"; all four files untouched |
| invalid UTF-8 file in the middle | exit 1, that file named; the other two **written** (F2) |
| unreadable file (`chmod 000`) in the middle | exit 1, reported as "not valid UTF-8"; the others written (F2) |
| unlexable file that declares one spelling | exit 1 with the lexer error only; the other file's use **rewritten** (F2) |
| read-only file (444) in a writable directory | exit 0, file replaced, mode kept |
| read-only directory after a written file | exit 1, "cannot write the file"; earlier and later files written (F7) |
| a file given twice | exit 0, formatted once; with `לאָז נעץ = 1 / דרוקן(נעצ)` put right, no false join |
| directory plus a file inside it | exit 0, every file formatted once |
| `fmt - file` and `fmt file -` | exit 64, usage; nothing written |
| idempotence | a second `fmt` of formatted files: exit 0, no byte changed |
| two files each declaring one spelling | exit 1, both places with their files, nothing written |

**Clean calls against `8562d619`:** 193 `.gikh` files from `Tests/Fixtures`, `Examples` and
`Spikes` (not `held/`), each as is and with its bidi markers stripped (386 inputs), each formatted
in its own call by both tools: 384 byte-identical outputs with equal exit status. The two others
are `Tests/Fixtures/W05/verify/variant.gikh` (both forms): it declares `ווייט־װערט` and uses
`ווייט־ווערט` (a recorded variant); the old tool joined them (exit 0), the new one refuses
(exit 1). That is D-0158 item 2 working, not a regression. `gikh fmt Examples` changes nothing
(section 6).

**Is "both spellings the build accepts" still meaningful?** As the code reads it, yes but not
as the ruling now reads: "accepted" = nothing removed, normalized, and the last letter is what
`fmt` leaves. The build now accepts every spelling except invisible characters, presentation
forms and wrong mark order, so the honest reading is "both spellings occur", minus those three.
`fmt` can still silently join two names that are both only used in one file, when they differ
in the last letter (F1); for a recorded variant it refuses.

## 4. Rulings (b) and (d)

**(b)** Scratch lexicon = `lexicon/` plus `zork` זאָרק, `blip` בליפּ, compound `blipzork`
זאָרק־בליפּ. Program: `let blipzork = 2`, in a function `let zorkBlip = 1; return zorkBlip`.
`to-yiddish` and `to-hybrid --no-target-facts` (both `--lexicon`, with and without
`--project`/`--module`) print the same two lines at 3:9 and 4:12 ("would be written
"זאָרק־בליפּ", which holds a compound lexicon entry and reads back as "blipzork"; the name stays
English"), exit 0; the dictionary directory stays empty. The keyword compound (`byCases` →
`דורך־פֿאַלן`, the word of `fallthrough`, real lexicon) also gives identical lines from both.

**(d)** A dictionary `M.zorkBlip` → `זאָרק־בליפּ`: `to-yiddish`, `to-hybrid` (Mode A),
`to-english` and `to-hybrid` (Mode B) with `--project` all exit 1 with the line
`…/לעקסיקאן.yaml:3: error: "zorkBlip" is written זאָרק־בליפּ, which holds a compound entry of the
lexicon and reads back as "blipzork"`, write no output and leave the dictionary unchanged. The
same with `byCases` → `דורך־פֿאַלן` (a keyword's compound) and the real lexicon. The five apps'
dictionaries load (section 1: every `to-yiddish --project` exit 0). The tool at `7b1caf77`
converted with the same dictionary with a warning (exit 0) and wrote `זאָרק־בליפּ` for both
names; the current `to-english --project` refuses that file, `to-english` without `--project`
gives `blipzork` for both, `compile` builds it. `gikh lexicon --add` writes the entry (F3); the
message gives no remedy (F4).

## 5. The tests

**Held and active copies.** All 19 active files `Tests/GikhCoreTests/T0189*`, `T0206*`,
`T0210*` are `cmp`-identical to `Tests/Fixtures/<T0xxx>/held/<name>.txt`; no held file of those
three families lacks its active copy, and no active one lacks a held file.

**Do the corrected tests pin (a)?** Read: `T0206_2` (three accept tests over 20 typings, the
two-names program through `compile` printing `1 2` in both declaration orders, the other two
build commands on that file, the `fmt` and `verify` controls) and `T0210_1` (the ~1500-name
property through `transpile-for-build` and `to-hybrid`). They pin "the build accepts and the
compiled program keeps two names". As the tests lane says itself, they do not look at Mode C's
text from `to-hybrid`/`transpile-for-build`, nor try a non-final letter in a label, a member,
backticks, an interpolation or after `#` in the build; my probe of section 2 covers those by
hand.

**Mutations** (`Sources/` edited by a scratch script, one at a time, `swift test --filter` with
`T0210_[2-6]|T0206|T0189|W05_|W06_|W02_`, and with `T0210|…` (T0210_1 included) for the (a)
mutants; each file restored right after its run; logs in scratch, deleted):

| # | Mutation | Result | Killed by (suites: tests) |
|---|---|---|---|
| K | control: `fmt` of files always exits 1 | killed | 9 suites, 35 tests |
| A1 | `transpile-for-build` refuses any word ending in a bare כ מ נ פ צ | killed | `T0206_2` (accept, two-names, one-letter control), `T0210_1` (4) |
| A2 | `to-hybrid` refuses a `.gikh` with such a word | killed | `T0206_2.toHybridAccepts…`, `…theOtherBuildCommandsTakeTwoNames…`, `T0210_1` (4) |
| A3 | B→C gives every word its final form before writing Mode C (joins the names in Mode C) | killed | `T0206_2.twoNames…` (2), `T0210_1.theBuildTakesEveryWordAsTyped`, `T0210_6` (3) |
| B1 | `to-hybrid` prints no collision line | killed | `T0210_2` (2) |
| B2 | `to-hybrid` prints only the first collision line | killed | `T0210_2` (2) |
| C1 | names compared file by file, not over the call | killed | `T0210_3.fmtOfSeveralFilesWritesNone…` |
| C2 | a join exits 0 | killed | `T0206_3` (3), `T0210_3` (2), `T0210_5` (1) |
| C3 | on a join, the files without a join place are still written | killed | `T0210_3.fmtOfSeveralFilesWritesNone…` |
| C4 | a non-final spelling counts as one the build accepts (F1's option i) | killed | only `T0210_5.control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared` (m11): the test pins the silent join of F1 |
| C5 | a file that cannot be read or lexed stops the call before any write (F2's fix) | **survived** | none: F2's behaviour is not tested either way |
| D1 | a colliding dictionary entry is reported, the conversion goes on | killed | `T0210_4.aHandMadeEntry…Refused` |
| D2 | the dictionary error names line 1 instead of the entry's line | killed | `T0210_4`, `T0189_2.aNameWrittenLikeACompoundEntryIsReported` |

Survivor: C5 only, and it is the behaviour F2 asks for. `jj diff --stat Sources` is empty after
the runs.

## 6. Regressions (run)

- Whole `swift test` (one run, nothing else building, 30-minute limit): `✘ Test run with 1234
  tests in 178 suites failed after 669.070 seconds with 76 issues.` Exactly 21 tests have "failed
  after", in exactly seven failing suites `T0157_1`..`T0157_4`, `T0158_1`..`T0158_3` (red by
  design). Nothing else fails.
- `swift build -Xswiftc -warnings-as-errors`: "Build complete!", no warning.
- `gikh verify Examples`: "verified 47 files: no problems", exit 0.
- `gikh fmt` of a copy of `Examples/`: exit 0, `diff -r` against `Examples/` empty.
- B→A: `gikh to-english Examples/<app>/<part> --project <copy> --module <M>` for the five apps
  (viewer: `Sources` and `Harness`): exit 0, `diff -r` against `.mode-a/<app>/<part>` empty for
  all six.
- A→B: section 1 (all byte-identical).
- Mode C: `gikh to-hybrid Examples/<app>/Sources -o <dir>` (and the viewer's `Harness`) with the
  tool at `@-` and the tool built from `8562d619`: all exit 0, `diff -r` empty for all six, the
  standard error identical.
- `lexicon/canonical.yaml`: `cmp` with `git show 8562d619:lexicon/canonical.yaml`: identical.
- Locked files changed in part 2: the intersection of `Tests/tests.lock` at `8562d619` with the
  files `jj diff --from 8562d619 --to @-` names is exactly the five known files
  (`Tests/Fixtures/W06/corpus/rewrites.gikh.expected`, `W02_0_LexiconLoading.swift`,
  `W05_2_Markers.swift`, `W06_1_Golden.swift`, `W06_2_RoundTrip.swift`), all changed in one
  commit (`uplqltykstxw`, the 0189 tests lane's proposed lock changes); `Tests/tests.lock` itself
  is unchanged. `scripts/testlock.py verify`: those five lines plus 34 "file is not locked" (the
  three families' suites and support files), nothing else.

## 7. Fit to merge and lock?

**Earlier reviews' "required before merge", against the tree** (not re-derived):

- `0189-review.md` §7: (1) F1 a name like a compound entry said on the first run, local names
  too: done (`T0206_1`, `T0210_2`; my (b) probe). (2) choice 1 recorded and pinned: D-0158
  item 1, now withdrawn by D-0162 and pinned the other way by `T0206_2`/`T0210_1` (A1–A3
  killed). (3) F3 one removal line after `#`: `T0206_4` holds it. (4) F5 docs: `open` is now
  described as reserved for the check in `docs/mode-b-lexer.md` 484-487 and
  `docs/lexicon-format.md` 710; the acronym clause is gone from the design document's rule 3.
  (5) tests for m04, m06, m07, m09, m24, m29: mapped in `Tests/Fixtures/T0206/README.md`.
  The five lock changes it signed off are the only locked files changed (section 6).
- `0206-review.md` §7: (1) F1 build agrees with `fmt`: moot, the check is withdrawn (D-0162).
  (2) F2 to-hybrid lines: done (B1, B2 killed). (3) F3 one call one program: done (D-0160 item
  3; C1, C3 killed), with the gaps F1 and F2 here. (4) tests for m10, m11, m07, m23, m25, m26,
  m27, m24: present (`Tests/Fixtures/T0210/README.md` map); m16, m17 removed with the function
  they tested (moot). (5) F4 decided: D-0160 item 4, an error (D1, D2 killed).

**Orchestrator's rule and ruling at wrap-up (2026-12-15):** a finding blocks the merge only if
it affects the five example apps or an ordinary program on the normal build path. On F1 the
ruling is option (ii): the current `fmt` behaviour stays (a non-final last letter is put right
unless both spellings are declared in the call's files), the separate-call case is an accepted
limit, and `T0210_5` may be locked as it stands. To record in `DECISIONS.md` with the silent
`1 2` → `1 1` example of F1 as the accepted limit.

**Blocks the merge and lock:** nothing. The five apps convert both ways byte for byte, verify,
format to themselves and give the same Mode C as `8562d619` (sections 1 and 6); F1–F7 concern
`fmt`, the dictionary tools and the docs, not the build path of an ordinary program.

**Follows as tasks:**

- F1 (decided (ii)): record the ruling; correct the comments of `NameSpelling.acceptedByTheBuild`
  and `joinedNames(in:)` and `docs/fmt-and-verify.md` 434-442, which still give "the build
  refuses" as the reason; say in §3.5a that a final-letter difference counts only when both are
  declared, and that a non-final spelling both only used is joined.
- F2: a `gikh fmt` call in which a file cannot be read or lexed writes no file (exit 1), with a
  test (mutant C5 survives today).
- F3: `gikh lexicon --add` refuses the entry ruling (d) refuses.
- F4: the ruling-(d) message says what to do (rename or remove the entry) and that nothing was
  written.
- F5: drop `to-hybrid` from the build-form sentence of `docs/fmt-and-verify.md` line 59 (or make
  `to-hybrid` check build form, a decision).
- F6: correct the A→B sentence of `0212-impl-report.md`.
- F7: one sentence in §3.5a on write errors after some files were written; the "not valid
  UTF-8" message for an unreadable file.
- Side note: the main checkout's `.mode-a/charts` and `.mode-a/viewer` dictionaries still have
  the old spellings (not in the repository; no check uses them).
- Test gaps the tests lane listed (Mode C text of `to-hybrid`/`transpile-for-build` for a
  non-final name; labels, members, backticks, interpolation, after `#` in the build): covered by
  hand here (section 2), worth a test before the next change to B→C.

## What was run and what was only read

Run: every probe and table above (tool built from `@-` in the workspace; tools built in scratch
from `git archive` of `8562d619`, `e13eb355`, `7b1caf77`, `f3664049`); one whole `swift test`;
13 filtered mutation runs; `swift build -Xswiftc -warnings-as-errors`; `testlock.py verify`.
Read only: the 0210/0212 reports and diffs, `DECISIONS.md` D-0158 to D-0162 in the main
checkout, the corrected held tests (not every line of `T0210_1`), the implementer's transcript
for the A→B command. Not run: `scripts/check.sh` as a whole, any GUI check. No command was
refused by the permission system. No spurious failure occurred. Scratch builds and outputs
deleted at the end; the workspace's own `.build` is left for the orchestrator to delete when
the lane is retired.

Not run: `scripts/check.sh` as a whole; the mark-order case of section 2's table (marked there);
`compile` of a name after `#` (no such macro); further mutants beyond the 13 in the table
(the orchestrator cut the count at wrap-up).

VERDICT: APPROVE

Nothing blocks the merge under the orchestrator's rule. To follow as tasks: F1 (ruling (ii) to
record; comments and docs), F2–F7.
