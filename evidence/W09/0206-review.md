# Task 0206: independent review (the changes the review of part 2 required)

Reviewer lane rev-0206, 2026-12-15, in the jj workspace `.worktrees/rev-0206`. Under review: the
two commits `nyqowrslonlv` (held tests activated) and `pwoysloooqmq` (sources, docs, design
document, report) on top of `ulqvruyxuqpq`. I wrote none of it and changed nothing but this file.

**Result:** the three rulings of D-0158 are carried out and the earlier F1 is fixed in every form
I could build. Three things are wrong and small: the build now refuses one kind of file that
`verify` passes and `fmt` leaves (finding 1), `to-hybrid` of an English file keeps a name English
without the line `to-yiddish` prints (finding 2), and `fmt` of a directory half-applies a join it
has just refused (finding 3). Approve with changes.

Everything below was run with the `gikh` built from this workspace (`swift build`, Swift 6.4.4)
in a scratch directory outside the repository, unless it says "read". "Base tool" is the `gikh`
built from an export of `8562d619` in the same scratch directory.

## 1. Findings, most severe first

### F1 (medium): the build refuses a file that `verify` passes and `fmt` does not change

The last-letter check does not follow `fmt` for a word that is a recorded variant of a keyword's
word. The compiled table has one such word that ends in a bare letter: `מיטטיפ`, the unpointed
variant of `מיטטיפּ` (`associatedtype`). `fmt` leaves it as a name and tells the user to
"write it … in backticks if it is a name". Following that advice:

```
לאָז `מיטטיפ` = 1
דרוקן(`מיטטיפ`)
```

| Command | Result |
|---|---|
| `gikh verify x.gikh` | `verified 1 files: no problems` |
| `gikh fmt x.gikh` | exit 0, prints nothing, file unchanged |
| `gikh compile`, `transpile-for-build`, `to-hybrid` | exit 1: `x.gikh:1:9: error: "מיטטיפ" is not in its official form "מיטטיף" (…); run: gikh fmt x.gikh` |
| base tool, `gikh compile` | builds, prints `1` |

So a file in official form is refused, the advice (`run: gikh fmt`) changes nothing, and the
"official form" named (`מיטטיף`) is a word nothing writes. Without the backticks the same three
commands refuse with the same line while `fmt` exits 0 and only repeats its keyword-variant
warning. Cause (read): `BuildForm.firstWordNotInFinalForm` asks only `finalForm(typed)` and the
mark rows; `ModeBFormatter.spellWord` first looks the typed word up as a recorded variant and
keeps a keyword's variant as it is.

The same cause gives a wrong form in the message, though no wrong refusal, for the seven recorded
variants that end in a bare פ (`טיפ`, `אפ`, `קלאפ`, `אראפ`, `קאפ`, `קניפ`, `קנופ`): the build says
`"טיפ" is not in its official form "טיף"`, while `verify` says the official spelling is `טיפּ` and
`fmt` writes `טיפּ`.

One word today, but the rule "what `verify` passes, the build takes" is broken by construction.
**Must change:** the build's refusal agrees with `fmt`: it never refuses a word `fmt` leaves, and
the form it names is the one `fmt` writes. A test for both.

### F2 (medium-low): `to-hybrid` of an English file keeps the name English and says nothing

`gikh to-hybrid a -o hy --lexicon lex --no-target-facts` on the earlier review's program: exit 0,
no output at all, and `hy/main.swift` holds `let overTake = 1` beside `let איבער־נעמען = 2`. The
program is right; the line `to-yiddish` prints is missing. Cause (read): the collisions are a new
field of `AToBResult`, not a warning kind, and the second caller of `AToB.transpile`
(`toHybridCommand`, the `.modeA` case) prints only `result.warnings`. This is the cost of choice
"collisions are not a warning kind": every caller must remember the second list. **Must change:**
`to-hybrid` prints the same line (one line of code), with a test.

### F3 (medium-low, the case the implementer named): `fmt` of several files applies half of a join it refuses

Reproduced. `d/one.gikh` declares `דעמפונג = 1` and `דעמפֿונג = 2` (a recorded variant and its
official spelling, both accepted by the build); `d/main.gikh` is `דרוקן(דעמפונג)`.

| Step | Result |
|---|---|
| `gikh compile d`, run | builds; prints `1` |
| `gikh fmt d` | exit 1; two `formatting would join two names` lines for `d/one.gikh`, which is left; **`d/main.gikh` is rewritten to `דרוקן(דעמפֿונג)`**, no line about it |
| `gikh compile d`, run | builds; prints `2` |
| base tool, `gikh fmt d` | exit 0; both files rewritten, so `one.gikh` declares `דעמפֿונג` twice (read; not compiled: Swift refuses that) |

How bad: it needs a program that uses a spelling the lexicon records as a variant as a name of
its own beside the official spelling, which is unusual. But where it happens the new behaviour is
worse than the old in one respect: before, the join was whole and two globals would not build; now the join
is half done, the program builds and prints something else, and the only notice is an error about
another file. The call does exit 1 and names the pair. `gikh fmt d/main.gikh` alone cannot know
and rewrites it (exit 0); that part is D-0035 item 7 and cannot be closed without a project view.

What closing it costs: `fmtCommand` formats every file of the call first and writes afterwards;
a file that holds any spelling of a group refused in another file of the same call is left too,
with its own line. No change to `ModeBFormatter`; the per-file result already carries the
groups. **Must change, or be recorded as a limit in `DECISIONS.md` and `QUESTIONS.md`** (the
orchestrator's choice; I recommend closing it for the files of one call).

### F4 (low, a decision to record): a project dictionary entry that holds the collision is written, with a warning, exit 0

The implementer left this as task 0189 made it and says so. With `p/לעקסיקאן.yaml` holding
`{namespace: Main, english: overTake, yiddish: איבער־נעמען}` and the earlier review's program:
`to-yiddish --project p` prints `p/לעקסיקאן.yaml:3: warning: "overTake" is written איבער־נעמען,
which holds a compound entry of the lexicon and reads back as "takeover"`, exits 0 and writes both
names as `איבער־נעמען`; the Mode B program prints `1 1` for `2 1`; `to-english` gives
`let overTake = 2` and `print(overTake, overTake)` (the dictionary entry wins over the lexicon's
compound when reading back). With the member entry `Main.Box` / `overTake` and with two globals
the Mode B program does not build (redeclaration). No tool writes such an entry any more (the
first run that did was part 2's, never merged), so it is hand-made, and it is reported on every
run. D-0158 item 3 says "never"; this is "never without a warning". It should be a refusal (exit
non-zero) or a recorded decision that a warning is enough.

### F5 (low): the build's advice for a name that is a keyword typed non-final

`לאָז אינ = 1` / `פֿאַר א אין [אינ] { דרוקן(א) }` built with the base tool (prints `1`). Now the
build refuses `אינ` at 1:8 and says `run: gikh fmt`; `fmt` exits 0, says nothing and writes the
keyword `אין` for the name, and the file no longer parses (`keyword 'אין' cannot be used as an
identifier here`). Loud, and choice 2 ("a keyword typed another way never counts") is what makes
`fmt` useful, so no change is asked; but nothing tells the user that the name must be renamed or
put in backticks. As an argument label (`ה(אינ א: Int)`) `fmt` makes it the keyword label and the
program still builds and prints the same.

### F6 (low): wording

`formatting would join two names: "אב<U+200B>גד" and "אב<U+200D>גד" (2:6), "אבגד" (3:6) would both
be written …`: "two" and "both" for three.

### Not found wrong

**F1 of the earlier review (item 3 of D-0158).** Fixture lexicon as in the held tests (`over`,
`take`, `count`, `last`, `show`, `box`, `print`, compound `takeover` איבער־נעמען; for the
three-word cases also `handover` לעצט־איבער־נעמען). For each program: `to-yiddish --lexicon
--project --module` (the first run, empty project directory), `to-english` back, a second
`to-yiddish`, `verify`, the English program compiled and run, the Mode B program compiled and run.

| Program | Kept English, one line per place | A→B→A | second run | English prints / Mode B prints |
|---|---|---|---|---|
| the earlier review's (global `takeover`, local `overTake`) | `overTake` ×2 | exact | same bytes | `2 1` / `2 1` |
| the same without `--project` | `overTake` ×2, exit 0 | — | — | — |
| two globals | `overTake` ×2 | exact | same | `2 1` / `2 1` |
| struct `Takeover`/`OverTake`, members, enum cases, generic parameters, both orders of argument label and parameter name, functions, key paths (11 lines) | `overTake` and `OverTake`, 17 places | exact | same | equal, but for the printed enum case name (Yiddish in Mode B, as for every name) |
| three files of one run: `takeover` in one, a local `overTake` there, a global `overTake` in another, both used in the third | 4 places in 3 files | exact | same | `2 1 7` / `2 1 7` |
| `handover`, `lastOverTake`, `lastTakeover`, `takeover`, `overTake` (both compounds in the lexicon) | `lastOverTake`, `lastTakeover`, `overTake` | exact | same | `3 4 5 2 1` / same |
| names that contain the compound: `overTakeCount`, `countOverTake`, `boxOverTakeCount`, `overTake2`, `` `overTake` `` beside `takeoverCount`, `countTakeover`, `boxTakeoverCount`, `over_take`, `take`, `over` | the first five | exact | same | `1 … 11` / same |
| with an unknown word, underscores, capitals: `overTakeZap`, `zapOverTake`, `_overTake`, `OverTake` beside `takeoverZap`, `zapTakeover`, `_takeover`, `Takeover`, `OVERTake`, `overTAKE`, `takeOver` | the first four | exact | same | equal |

No project dictionary was written in any of these runs.

**What F1 costs in English.** The five example apps: `to-english` of every `.gikh` and
`to-yiddish` back (section 4) prints no compound line, `0 names stay English`, and no name stands
in an isolate as English in the output. The real lexicon: the canonical and suggested tiers hold
exactly one entry with a maqaf, `fallthrough` דורך־פֿאַלן (suggested), a keyword's, which the
keyword-collision step already covered (`byCases`). So the rule keeps no name English today that
was not kept before. `candidates.yaml` has 27 lines with a maqaf; each one that is promoted while
its words are also entries blocks exactly one English name per spelling (the words in that order).

**The last-letter check (item 1).** Refused by `compile`, `transpile-for-build` and `to-hybrid`
alike, nothing written, at the word's own line and column, with `נעצ` for `נעץ` in a file
otherwise in `fmt` form: a declaration, an argument label (declared and at the call), a member
after `.`, in backticks, in an interpolation, before `_`, before a digit, as the first, middle
and last word of a hyphenated name, a type name after ״, after `$`, in a key path, an attribute
name, a macro name after `#`, a generic parameter, a name with Latin letters after it; also the
keyword `אינ` for `אין` and the acronym `נ״מ` for `נ״ם`. Built and run (and unchanged by `fmt`,
clean in `verify`): the same word in a string, a raw string, a multi-line string, a line comment,
a block comment and a regex literal; the one-letter names `מ`, `נ`, `` `כ` ``, `״צ`, `מ־נ`,
`נעץ־מ`, `פ2`, `_מ`; words that end in a pointed letter or a ligature (`קאָפּ`, `שיפֿ`, `טאָכּ`,
`אױ`, `נײַ`); acronyms (`או״רל`, `דזשסא״ן`, `״או״רל`); English names and names of mixed script.

Names a program must type from elsewhere (read, by script): no Yiddish word of two letters or
more in the code of `Sources/ביבליאָטעק` (1718 words), in `CompiledBibliotek.swift` or in the three
project dictionaries of `Examples/` ends in a bare כ מ נ פ צ. The repository has no `.gikh` file
of the wrapper library (it is generated Swift); all 47 `.gikh` files of `Examples/` pass
`transpile-for-build`, and `to-hybrid` of each app passes (section 4). I compiled no app.

**`to-hybrid` makes only the last-letter check.** Not a hole that changes a program: a file not
in build form in another way (markers, a variant of a keyword) was converted by `to-hybrid`
before this task too, and B→C reads the names as written, so no two names are joined. It is an
inconsistency (the build refuses a file `to-hybrid` converts) that predates the task.

**`fmt` never joins (item 2).** With the pairs `נעצ`/`נעץ` and `אב<U+200B>גד`/`אבגד`, both
declared: refused, exit 1, file byte-identical, two lines, for `let`, `var`, a tuple pattern,
functions, parameters, an argument label against its parameter name, closure parameters (typed
and bare), `for`, `if let`, `guard let`, `while let`, `case let`, `if case`, `catch let`, types,
enum cases, associated value labels, generic parameters, members, an extension's members, a
protocol's requirements, associated types, `init` and `subscript` parameters, a capture list, a
setter's parameter, `$` names, type aliases, nested types, a label against a variable, two
scopes, and a name in backticks against one without. Not counted as declared: statement labels
(`נעצ: פֿאַר … { נעץ: פֿאַר … }` is joined, exit 0; Swift then refuses the reused label, so it is
loud) and `import` names. Three spellings all declared: three lines, exit 1, unchanged. Two
declared and a third only used: refused. One declared and two only used: put right with a
removal line each, and `fmt` twice is `fmt` once. `gikh fmt -`: exit 1, nothing on standard
output. `to-english` and `to-yiddish` of such a Mode B file: exit 1, nothing written, input
untouched. A directory: exit 1 (and F3).

**Marked entries (choice 4), run with a temporary table.** `lexicon/` copied to the scratch
directory with two more suggested entries, `קמ` (`km`) and the compound `אב־גרעפ` (`abgrep`), both
`non-final: true`; `gikh lexicon --check` of the copy: no conflicts; its `--spelling-table`
written over `Generated/CompiledSpellingTable.swift` (two more rows, `קם` → `קמ` and `גרעף` →
`גרעפ`) and built. `קמ`, `קמ־קמ`, `אב־קמ`, `קמ־אב`, `״קמ`, `אב־גרעפ`, `גרעפ` and `/(קמ)` in a
string: `verify` clean, `fmt` changes nothing, `transpile-for-build` and `to-hybrid` exit 0. `קם`
alone and inside `אב־קם־גד`: `verify` reports it, all three build commands refuse at the word
(1:8, 1:11) with `"קם" is not in its official form "קמ"`, `fmt` puts it right. `קמא` is left,
`אקמ` becomes `אקם` (the mark is the word's, not the letters'). The generated file was then put
back (`jj diff --stat Sources`: nothing) and rebuilt.

## 2. The held-test correction and the activated suites

`ulqvruyxuqpq` changes one line of held `T0206_3`: the other name of a pair is picked with
`T0189.same(name, pair.first)` and not `name == pair.first`. Right: `String ==` compares by
canonical equivalence, and U+FB1F equals U+05F2 U+05B7 under it, so for the presentation-form pair
the test took the second name for the first and then excluded every place of it. No weaker:
`name` is one of the two strings of the pair, and the line above requires that they differ by
scalars, so the new test is true for exactly the first name; for the other 13 pairs it picks what
`==` picked. The six files of `Tests/Fixtures/T0206/held/` are byte-identical (`cmp`) to the six
`Tests/GikhCoreTests/T0206*.swift`.

The tests accept any column inside the name (`columns: column...column + length - 1`), which is
why the position mutants m13, m14 and m18 below survive.

## 3. Mutation

27 mutants of the changed logic and a control, one at a time; after each, `swift build` and
`swift test --skip-build --filter 'T0206|T0189|W05_|W06_'` (235 tests in 34 suites, green
unmutated). Every file was restored after its run; `jj diff --stat Sources` is empty at the end.

| Id | Mutation | Result |
|---|---|---|
| control | `AToBConverter` step 5 never runs | killed (4 tests) |
| m01 | step 5 also for a name a dictionary entry gives (`candidates.isEmpty` dropped) | **survived** |
| m02 | step 5 also when the reading is the name itself | killed (3) |
| m03 | step 5 reads the lexicon's spelling, not the one `fmt` writes | **survived** (may be equivalent: I did not find an input that tells them apart) |
| m04 | the collision is recorded but the name is written in Yiddish | killed (3) |
| m05 | the name stays English but nothing is recorded | killed (1) |
| m06 | `compoundReading` returns the word-by-word reading | killed (6) |
| m07 | `joinedNames`: a word that comes out as a keyword's word is counted like a name | **survived** |
| m08 | the same for a word after `#` | **survived** |
| m09 | "both declared" needs one declared spelling | survived, equivalent (two names are needed afterwards anyway) |
| m10 | the rule "both are spellings the build accepts" removed | **survived** |
| m11 | "accepted by the build" ignores the last letter | **survived** |
| m12 | no join looked for when only invisible characters were removed | killed (1) |
| m13 | the place of a name in backticks is the backtick's column | **survived** |
| m14 | the place said is the first one, not the declaration | **survived** |
| m15 | the removal lines come from the lexer's list again (review F3) | killed (2) |
| m16 | the build check does not excuse a marked entry | **survived** |
| m17 | the build check accepts a marked entry's word typed with a final letter | **survived** |
| m18 | the build's column is the token's, not the word's | **survived** |
| m19 | the build checks only the last word of a name | killed (3) |
| m20 | `transpile-for-build` and `compile` do not make the check | killed (2) |
| m21 | `to-hybrid` does not make the check | killed (1) |
| m22 | `fmt` prints the join and writes the file | killed (3) |
| m23 | `fmt -` prints the join, writes standard output, exits 0 | **survived** |
| m24 | the collisions are not counted among the names that stay English | **survived** |
| m25 | `to-english` prints the join and writes the file | **survived** |
| m26 | `to-yiddish` of a Mode B file prints the join and writes the file | **survived** |
| m27 | `to-yiddish` prints only the first collision line of a file | **survived** |
| m29 | "accepted by the build" ignores a removed invisible character | killed (1) |

12 killed (the control among them), 16 survived, of which one is equivalent and one may be. What
the survivors say: the second half of the accepted rule for `fmt` ("both are spellings the build
accepts", m10, m11) has no test at all, nor has "a keyword typed another way never counts" (m07,
m08); the marks in the build check are untested (m16, m17; the function takes a `marks:` table
for exactly this); the refusals of `fmt -`, `to-english` and `to-yiddish` of a Mode B file are
untested (m23, m25, m26); "one line per place" is untested (m27).

## 4. Regressions

| Run | Result |
|---|---|
| `swift test` (once, whole) | `1199 tests in 172 suites`, 76 issues; 1178 pass, 21 fail; the seven failed suites are `T0157_1` to `T0157_4` and `T0158_1` to `T0158_3`, nothing else |
| `gikh verify Examples` | `verified 47 files: no problems`, exit 0 |
| `gikh transpile-for-build` of each of the 47 `.gikh` files of `Examples/` | exit 0, all 47 |
| `gikh to-english Examples/<app>/<top> --project Examples/<app> --module <target>` against the main checkout's `.mode-a/` | byte-identical: cli 7, swiftui 8, charts 8, swiftdata 10, viewer 9 and Harness 1; exit 0, no warning, `0 ambiguous places` |
| that English back with `to-yiddish` (project dictionary copied to scratch) | all 43 files byte-identical to the committed `.gikh`; `0 names stay English`; no compound line; the three dictionaries unchanged |
| `gikh to-hybrid Examples/<app>/Sources -o <dir>` with this tool and with the base tool (`8562d619`) | exit 0 both; 14, 16, 16, 20, 18 files; `diff -r`: identical for all five |
| `lexicon/canonical.yaml` against `8562d619` | unchanged (`git diff --stat`: nothing) |
| files of the two commits outside `Sources/`, `docs/`, `evidence/` | the six new `Tests/GikhCoreTests/T0206*.swift` and `gikh-design_5.md`; no locked file |
| `python3 -I scripts/testlock.py verify` | 25 problems: the 5 locked files part 2 changed as proposed (`W06/corpus/rewrites.gikh.expected`, `W02_0`, `W05_2`, `W06_1`, `W06_2`), 19 files not locked (7 of `Tests/Fixtures/T0206/`, 6 `T0189*`, 6 `T0206*`), and the line about commit `ab3683480`. Nothing else |

No app was built or launched; no GUI check. `scripts/check.sh` was not run.

## 5. The choices of the implementation report (its section 5 and section 2)

| Choice | Verdict |
|---|---|
| "Two names" for `fmt`: both declared in the file, or both accepted by the build; file-wide, scopes not looked at | Sound as a rule. Declarations are found in every form I tried but statement labels (loud). Its second half has no test (m10, m11). Across files: F3 |
| A keyword typed another way is not a join | Sound; without it `fmt` could not do its work. Untested (m07, m08); see F5 for what the user is told |
| F1 looks at the name alone | Sound, and needed for the round trip of a program that holds only `overTake`. Costs no English today (one compound entry, a keyword's) |
| The build refuses a marked entry's word typed with a final letter | Sound; it is what `verify` reports and `fmt` rewrites (run, with a temporary table). Untested (m17) |
| `to-hybrid` makes only the last-letter check | Acceptable; no program changes by it. The wider inconsistency predates the task |
| `to-yiddish` and `to-english` of a Mode B file refuse a join | Sound; exit 1, nothing written, input untouched (run). Untested (m25, m26) |
| Collisions as `AToBResult.compoundCollisions`, not a warning kind | Acceptable given the locked `W06Support.swift`, but it is the cause of F2 |
| "and for acronyms" dropped from the design document | Sound. The sentence now reads "where convention wants it, as for some words from Hebrew", which is the user's wording (D-0144 item 1) |
| The `--lexicon` gap left open and documented | Sound. The round trip stays exact, no text is lost, and `docs/a-to-b.md` §8 says what is not honoured and why. Honouring it in A→B alone would make `to-yiddish` write files the build now refuses |

None of the choices loses a user's text. The only silent change of a program I found is F3.

## 6. What I ran and what I only read

Run: everything in sections 1 to 4 (the probes with the built `gikh`, the base tool built from an
export of `8562d619`, one whole `swift test`, 28 filtered test runs for the mutants, the lock
verifier). Read only: the sources named as causes in F1 and F2, the documents' diffs, D-0144,
D-0146, D-0156, D-0158 and the task file in the main checkout. Not run: any app build or launch;
`scripts/check.sh`; F1 with the real lexicon's `byCases` (the earlier review ran it; the code path
is unchanged); a project dictionary entry on a library name.

No command was refused by the permission system. Nothing went to `evidence/spurious/`. The
scratch directory was deleted.

## 7. What must change before merge and lock

1. **F1:** the build's last-letter refusal agrees with `fmt`: a word `fmt` leaves (a keyword's
   recorded variant kept as a name, in backticks or not) is not refused for its last letter, and
   the official form in the message is the one `fmt` writes (`טיפּ`, not `טיף`). With a test.
2. **F2:** `to-hybrid` of a Mode A file prints the compound-collision lines. With a test.
3. **F3:** either `gikh fmt` leaves every file of one call that holds a spelling of a group it
   refuses in another file of that call, or the limit is recorded in `DECISIONS.md` and
   `QUESTIONS.md` as accepted.
4. **Tests for the surviving mutants that guard decided behaviour:** m10 and m11 (two spellings
   the build accepts, neither or one declared), m07 (a keyword's two accepted spellings in one
   file are formatted), m16 and m17 (a marked entry through `firstWordNotInFinalForm(_:marks:)`),
   m23, m25, m26 (the three other refusals write nothing and exit non-zero), m27 and m24 (one line
   per place; the count).
5. **F4** recorded as a decision (a warning is enough, or the run fails).

VERDICT: APPROVE WITH CHANGES
