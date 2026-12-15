# Tasks 0193, 0194, 0197: tests lane report (held suites)

Workspace `.worktrees/t0193-tests`, parent commit `fadbe12d`. Apple Swift 6.4.2. Nothing under `Sources/`,
`scripts/`, `lexicon/`, `bibliotek/` or any locked file was changed. No fix was written, not even as a prototype.

## What was delivered

`Tests/Fixtures/T0193/held/` (five `.swift.txt` files, activated by copying to `Tests/GikhCoreTests/` without
`.txt`; `Tests/Fixtures/T0193/README.md`): 4 suites, 28 tests (15 fail today, 13 controls pass today).

Every program is English text in the test source. A test converts it with the `gikh` of the build (`to-yiddish`,
`to-hybrid`), and either compiles and runs the English and the Mode C and compares what they print, or reads the
Mode C text and the fallback report. No lexicon word is written in the files (the respelling lane has nothing to
change in them); where a test needs the Yiddish of a name it reads it from Mode C.

### T0193_1_ExtensionMembersUnderIf (task 0193)

| Test | Today | Pins |
|---|---|---|
| `modeCMeansTheOwnMember` (7 programs) | fails | English and Mode C print the same: the review's program; `#if true` on `String.count`; the member in `#else`; in `#elseif` (with an `#else` after it); two nested `#if` with the literal above the extension; conditions the tool cannot evaluate (`DEBUG`, `os(Linux)`, `canImport(Foundation)`), two members in one branch; the member in the second extension of the file with a chain `\CGPoint.y.count` |
| `theComponentStaysYiddishAndIsNotReported` (same 7) | fails | no literal ends in the English name, no `key-path` row for it, B→C→B exact |
| `aRootFromDictionary5StandsBackToo` | fails | R1 (b): `@Environment(\.dismiss)` and `.environment(\.layoutDirection, …)` beside own members under `#if` / `#else` (text only) |
| `withoutTargetFactsToo` | fails | the same with `--no-target-facts` (the rule reads the file) |
| `control_modeCMeansTheSame`, `control_theComponentStaysYiddish` (5 programs) | pass | a direct member; the whole extension under `#if`; a false condition (value only); members of an own type under `#if` in its body and extension, in one file and in two |
| `control_whatIsNotAMemberDoesNotStandBack` | passes | a nested type's property, a method's local and a closure's local under `#if` inside the extension do not make R1 stand back: `zzProbe(\CGPoint.y)` stays `stored at 8`, two `key-path` rows |
| `control_anIfElsewhereInTheFileChangesNothing` | passes | `#if` in an own struct and at file scope: the library's `y` is still written in English |

### T0194_1_TupleLabelsAcrossFiles (task 0194)

| Test | Today | Pins |
|---|---|---|
| `modeCCompilesAndMeansTheSame` (8 programs) | fails (swiftc: no member) | the review's program with `["abc"].map(\.count)` beside it; a tuple typealias with the alias as written root; a function result; a stored property's type with a tuple in a tuple; typealiases of typealiases (every component a label); a tuple literal of another file; a label in a generic argument, under an optional (`\.?.count`) and in a closure's parameter type; three files with the declaration under `#if` |
| `theLabelStaysYiddishAndIsNotReported` (same 8) | fails | no literal ends in the English word, no `key-path` row, B→C→B exact |
| `theTwoStepsCarryTheLabels` | fails | `target-facts` + `--target-facts` gives the same files as the one command, and the labels stay |
| `control_modeCMeansTheSame` (2) | pass | everything in one file; a member access (not a key path) on a tuple of another file |
| `control_withoutTargetFactsOnlyTheFileStandsBack` | passes | the documented opt-out: English name, one row |
| `control_aParameterLabelOfAnotherFileIsNotATupleLabel` | passes | `func take(count:first:)` elsewhere: `\.count`, `\.first` are still written in English and reported (§4.9a: parameters do not count) |

### T0197_1_KeywordLabelsInCompoundNames, T0197_2_KeywordLabelRules (task 0197)

| Test | Today | Pins |
|---|---|---|
| `modeCCompilesAndMeansTheSame` (8 programs) | fails | the review's program; a single label and overloads that differ only in a keyword label (`go(in:)`, `go(for:)`); a name without base and with `self.`; an unapplied method, a static method, `init(for:)`, `init(in:for:)`; a free function and an enum case; declaration and name in two files; a library member (`first(where:)`, `contains(where:)`); a library requirement (`Shape.path(in:)`) |
| `twoFilesWithoutTargetFacts` | fails | the two-file program with `--no-target-facts` |
| `theNameHasTheLabelsOfTheDeclaration` | fails | the compound name's labels are the declaration's, no `in:`/`for:` in Mode C, no report row for them |
| `aReservedWordIsWrittenAsInTheCall` (52 words) | fails | each reserved word of the keyword table as a label: the name's labels equal the call's and the declaration's and are not English |
| `theProgramOfEveryKeywordMeansTheSame` | fails | one program with all 102 words compiles and prints the same |
| `aReservedWordInACompoundNameIsAName` (51 words), `theWordOfLetInACompoundNameIsAName` | fail | `BToC.transpile`: the Mode B word is kept, its three map entries are `name`, no fallback, map invariants, C→B exact |
| `control_modeCMeansTheSame` (3 programs) | pass | keyword labels outside compound names (subscripts, calls, trailing closures `} in: { }`, enum payload patterns, function types, tuples, cases named by keywords); compound names with ordinary labels; keywords that are keywords beside colons (`[self: 1]`, `[nil: 2]`, ternaries in arguments, `case 1:`/`default:`, statement labels, `catch is`) |
| `control_aContextualWordIsWrittenAsInTheCall`, `control_aContextualWordInACompoundNameIsAName` (50 words) | pass | the contextual words are right today |
| `control_theListsAreTheKeywordTable` | passes | the two lists plus `inout` are the compiled keyword table without the `#` words: a new keyword must be classified |
| `control_theProgramOfTheContextualWordsMeansTheSame`, `control_declarationsAndCallsOfEveryKeywordKeepTheirLabels`, `control_declarationAndCall` (6 words) | pass | declarations and calls keep their labels |

## Facts found on the way

- **0197 is every reserved word and every form.** B→C writes the keyword's English for a label inside a compound
  name for 52 of the 102 words Swift accepts as labels (those the parser lexes as keywords), in every form tried:
  `x.f(a:in:)`, `f(in:)` without a base, `T.f(in:)`, `T.init(for:)`, an enum case, also with one label. The 50
  contextual words are right. `inout` cannot be a label. Outside compound names nothing was found wrong.
- **0197 also breaks names of library members:** `numbers.first(where:)` becomes the Yiddish base name with `(where:)` and does not
  compile; the call `first(where: …)` is right.
- **0193 is silent also on the standard library:** `extension String { #if true var count: String … }` prints `3`
  in Mode C where the English prints `own count`.
- **0194:** all eight ways of declaring the label elsewhere fail the same way (loud).
- A→B takes a contextual keyword used as a label for a name: with no lexicon word it stays English in Mode B
  (`open`, `get`, …). Not this task's; it is the ordinary "no lexicon word" case.

## Red run

`evidence/W09/0193-red-run.log` (condensed from the console output; expectation stated per test). 28 tests: 15 fail,
13 pass, none against its expectation. Every argument of every failing parameterized test fails. The whole suite
with the held files active: 1143 tests, failing suites are `T0157_*`, `T0158_*` and the four held ones; outside the
held suites 21 tests fail, all in `T0157_*`/`T0158_*`. After the run the copies were removed from
`Tests/GikhCoreTests/`.

swift-testing's console output loses lines after very long compiler messages (one case's lines were missing); the
counts were taken from the result lines and without line anchors. No unexplained failure occurred; nothing was put
in `evidence/spurious/`.

## The lock

`python3 -I scripts/testlock.py verify`: `10 problem(s)` before the commit, all of them the five new files
(`file is not locked` and `uncommitted new file under a locked directory`); after the commit the five
`file is not locked` remain (plus the README). That is expected: the files are for the orchestrator to lock
(`testlock.py add`), I locked nothing and changed no locked file. `Tests/` is committed alone (rule 7); the
evidence is a second commit. The files are `.swift.txt` under `Tests/Fixtures/`, so rule 9 does not see them.

## Choices no decision settles (not decided here)

1. **A false or unknowable condition (0193).** B→C cannot evaluate `#if`. If the fix stands back for a member in
   every branch (what the review proposes), then for a branch that is not compiled the key path becomes the
   wrapper's (`computed` instead of `stored at 8`): the value is the same, the identity differs, unreported. The
   tests pin only the value there (`control-false-condition`, the second literal of `else-branch`), not the name
   written. Evaluating `true`/`false` literally would be more faithful for those two cases only.
2. **Members of another type's extension (0193).** D-0135 choice 4 says "any extension of the file": a `y` declared
   in `extension CGSize` makes `\CGPoint.y` stand back too. Not pinned either way, with or without `#if`.
3. **How the labels reach the other files (0194).** A new fact, or the labels inside `declaredNames`: the tests go
   through the commands and accept both. Putting them into `declaredNames` would make the `variadic`, `attribute`
   and `tuple-label` rules and own-protocol detection stand back for those words too; a new fact needs
   `T0134_5_FactsFormat` and `docs/b-to-c.md` §4.9a looked at (a locked test may fix the list of fact kinds; not
   checked).
4. **`offset`/`element` as own labels in another file (§4.16, class `tuple-label`).** Same symptom as 0194
   (`steps.map(\.offset)` with `typealias Step = (offset: Int, element: String)` elsewhere does not compile), but
   §4.16 documents it as a limit ("neither do tuple labels declared in another file"). Not pinned; with the fix of
   0194 the limit can probably be closed. Even in one file an own `offset` label beside `enumerated()` cannot both
   be right.
5. **A library requirement named by a compound name (0197).** `bar.path(in:)` on an own `Shape`: both
   the wrapper's Yiddish name with its Yiddish label and `path(in:)` (the requirement) compile and print the same (tried by editing Mode C
   by hand). The test pins the meaning only. If the English form is chosen it needs report rows.
6. **Text of the compound name for a library member (0197).** Pinned only through the meaning
   (`library-member`): the label must be the wrapper's.
7. **`#selector(f(for:in:))`** was left out: the selector string follows the Yiddish labels of the declaration, so
   English and Mode C print different strings whatever the fix does. Whether that is acceptable is its own question.

## What a wrong implementation could still pass

- 0193: a fix that looks only at the first level of `#if` is caught (nested), one that ignores `#else`/`#elseif` is
  caught; one that takes every `var` anywhere inside the extension is caught by the control. Not caught: a fix
  that stands back only in the R1 (a) form and forgets R1 (b) at run time (R1 (b) is tested by text only);
  an extension member under `#if` in ANOTHER file (limit 1 of §4.17, unchanged).
- 0194: a fix that makes R2 never apply to a literal without a root would pass these suites; the locked `T0156_*`
  goldens catch it. A fix that collects tuple types but not tuple literals, or only typealiases, is caught. Labels
  of another MODULE of the project are not tested (limit 2).
- 0197: a fix by token position instead of syntax (a keyword word between `(`/`:` and `:`) is checked only by the
  control `control-keywords-stay-keywords`; forms not in it (for instance a ternary inside a dictionary literal on
  several lines, `default:` after an empty `case`) could go wrong unseen. The fallback report is checked only for
  the review's program. `gikh compile` itself is not run (the tests build as it builds).
- All: programs are compiled with `swiftc -swift-version 6` on macOS only; warnings are not checked.

## Verified, and not

- Verified by running: the red run above; the whole suite; the lock verifier; that the expected result is
  reachable, by editing Mode C by hand and compiling, for: the review's program of 0193, `else-branch`,
  `elseif-branch`, nested `#if`; the review's program of 0194 and nested tuples; a nine-form program of 0197,
  `library-member`, `library-requirement` (both forms).
- **Not verified:** no prototype of any fix was built, so no green run exists. For the programs not named above
  (`conditions-the-tool-cannot-evaluate`, `second-extension-and-a-chain`, `if-true-standard-library`, five of the
  0194 programs, `single-label-overloads`, `inside-the-type`, `on-the-type`, `two-files`, the program of every
  keyword, the whole of `T0197_2`) reachability rests on their English compiling and on today's failure being the
  defect's own message (read in the log for each), not on a run. If one of them cannot be made to pass by a right
  fix, that is a bug in the test and goes through the lock-change procedure.
- No 0193 suite at the level of `BToC.transpile` was written (the T0156_2 kind); the text tests go through the
  commands.

## Clean-up

Scratch probes are in the job's temporary directory, outside the tree. The workspace's `.build` (the only build
directory created) is deleted after the last run.

VERDICT: DELIVERED (held tests written and red; not locked; no green run)
