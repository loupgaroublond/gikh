# Tasks 0204 and 0205: independent review of the implementation

Reviewer: claude-fable-5-2 (wrote none of it). Complete. Workspace `.worktrees/rev-0204`, on `zqzmpvpl`
(`18527ae8`); implementation diff `mnkszspu..zqzmpvpl`. Apple Swift 6.4.4, macOS SDK 27.3.
"Base tool" below is `gikh` built from a `git archive` of `a387fab4` in my scratch directory.

Probes are English programs: A→B, B→C with the report, C→B and B→A compared byte for byte, the
English program and Mode C (built as `T0193.outcomes` builds it) compiled and run, outputs compared.
Everything under "Findings" was run unless it says "read".

## Findings

### F1 (highest). Mode C compiles and calls the library's member instead of the program's own

The rule restores a label when the target's facts show no own declaration. A declaration of the
program that the facts cannot show, on a receiver that also has a library member of that name and
those labels, is then replaced by the library's member, and the compiler says nothing. §4.18 limit 4
names this as "not constructed". It is constructed here, two ways; the base tool gives the right
program in both.

**(a) Another module of the project.** Module `ZzLib` (converted as a target of its own):

```swift
extension Array {
    public func drop(while test: (Element) -> Bool) -> [String] { ["the program's own drop"] }
}
public func zzShow(_ x: Any) { print(x) }
```

and the program that imports it:

```swift
import Foundation
import ZzLib
let xs = [3, 1, 2]
zzShow(xs.drop(while: { $0 > 2 }))
```

| | Mode C of the call | prints |
|---|---|---|
| English | | `["the program's own drop"]` |
| base tool `a387fab4` | `xs.drop(בשעת: { $0 > 2 })` | `["the program's own drop"]` |
| this change | `xs.drop(while: { $0 > 2 })` | `[1, 2]` |

The only trace is the report row `4 26 untranslated … while בשעת`.

A second program with an own sequence type (`struct Ring: Sequence` with its own `drop(while:)`)
could not be run: Mode C of an own `Sequence` conformance is refused with the base tool too
(`does not conform to protocol 'Sequence'`; with `IteratorProtocol`, `cannot find type
'Iterator־פּראָטאָקאָל'`), a matter outside this task.

**(b) Another file under `--no-target-facts`.** The same extension and call as two files of one
target (`Lib.swift`, `main.swift`):

| | prints |
|---|---|
| English | `["the program's own drop"]` |
| this change, with the facts | `["the program's own drop"]` (the rule stands back) |
| this change, `--no-target-facts` | `[1, 2]` |
| base tool, `--no-target-facts` | `["the program's own drop"]` |

The implementation report says of the opt-out "the own members of the other file get English
labels: the documented nature of the opt-out, loud". It is loud only while the receiver has no
library member of that name and labels. The opt-out is known to change meanings elsewhere
(`T0145_2.withoutTheFactsTheSameSourceCompilesAndMeansSomethingElse`), so (b) is a new instance
of a recorded hazard; (a) is new: before this change no rule of B→C I know of made a
cross-module call silently mean the library's member when the build used the facts.

Inside one target with the facts I could not make the rule silent (see "What held").

### F2. An own member with a labelled variadic parameter is refused (regression, loud, not a recorded limit)

One file:

```swift
struct Bag { func zzq(items: Int...) -> String { "zzq \(items.count)" } }
print(Bag().zzq(items: 1, 2, 3))
```

Base tool: compiles, prints `zzq 3`. This change: `bag.zzq(items: 1, 2, 3)` with the declaration
`zzq(זאַכן:)`: `error: extraneous argument label 'items:' in call`, and a row
`untranslated … items זאַכן` that calls the program's own label a missing symbol.
`canCall` lets several unlabelled arguments stand for one **unlabelled** parameter only
(`variadic = !isTrailing && label == ["_"]`); after a labelled parameter the further arguments
find no parameter and the rule does not stand back. `zzq(items: 1)` and `zzq(from: 1, 2, 3)` with
`_ rest: Int...` are right. The declaration is in the same file, so nothing of limit 4 excuses it.

### F3. Loud regressions that are recorded limits (confirmed, for the record)

Each compiled with the base tool and is refused now; each also gets `untranslated` rows for labels
that are the program's own.

- An enum case with a payload in another file while any function of the target has the same base
  name: `enum Kind { case zzk(for: Int) }` and `struct Other { func zzk(with n: Int) }` in
  `Decls.swift`, `Kind.zzk(for: 12)` and `if case .zzk(for: let n) = k` in `main.swift`:
  `incorrect argument label in call (have 'for:', expected 'פֿאַר:')` (§4.18, fourth stand-back
  condition; choice 3).
- A nested type of another file through its outer type, `Outer.Zzn(for: 2)` (limit 4).
- Another module's own member, `Bag().zzq(for: 1)` with `Bag` in `ZzLib`: base tool prints `Bag.zzq 1`; now
  `incorrect argument label in call (have 'for:', expected 'פֿאַר:')` (limit 4).

`callAsFunction` with labels through a property (`Outer().zzc(for: 1)`) is refused by the base
tool too (`cannot call value of non-function type`), so limit 4 is wrong to list it as something
that "compiled before the rule".

### F4. The stand-back for "dictionary 2 has the name" has no effect today and no test

`wrapped.contains(name)` can only be true for an ASCII Yiddish base name. The manifest has one
such name, `subscript` (883 entries read), which is never a member name after a dot. Mutant R1
(condition removed) survives the seven suites. Harmless; the doc presents it as a working
condition.

### F5. Minor

- The task field of the new rows is empty, so `scripts/examples/fallbacks.py` adds, besides
  "N untranslated fallbacks", the line `class untranslated: task '' has no file tasks/-*.md`
  (run on a probe; see "The report rows"). An app with such a member fails either way, as the
  implementer says; the second line misleads.

## What held (item 1, one target, with the facts)

All run; "same" means the English program and Mode C print the same, C→B and B→A byte-exact.

| Program | Result |
|---|---|
| Three files. Own English-standing members declared in another file: by a protocol (`zzq(for:)`, also called through `any Frobber`), in a protocol extension with a default left out (`zzp(with:extra:)`), overloaded by labels (`zzr(from:to:using:)` with a default left out and a trailing closure, `zzr(with:)`), `static` (`zzs(of:)`), in a nested type (`Bag.Inner().zzt(at:)`), with an unlabelled variadic before a label (`zzv(1, 2, 3, by:)`), an `override` in a third file of an own base class, in an extension of `Array` (`zzw(while:)`), an enum case with a payload and a default; compound names `bag.zzq(for:)`, `Bag.zzs(of:)`, `bag.zzr(from:to:using:)`; a pattern `case .zzk(for: let n, name: _)`; beside the library's `drop(while:)` | same; the one `untranslated` row is `while` |
| Own `Bag.drop(first:)` and `Bag.subdata(in:flag:)` in another file beside the library's `drop(while:)` and `Data.subdata(in:)` | `drop`: right, row for `while` only. `subdata`: the library's call keeps `אין:` and is refused (limit 1, loud, as claimed) |
| Library calls inside a closure, a string interpolation, both clauses of `#if`, after `[keyPath:]`, through `e!.` and `e?.`, `3.advanced(by:)` | same; a row per label |
| `.zzmake(for: 1)` (implicit member, own static), `.init(zzsize:)`, `Grid.init(zzsize:)`, a subscript `g[zzrow: 1, col: 2]` | same, untouched, no rows |
| `#selector(Target.zzq(for:))`, `#selector(t.zzr(with:and:))` with own `@objc` members | text only: the labels stay Yiddish (own members). Not run: `NSObject` and `@objc` do not convert to a compiling Mode C with either tool |
| Operators with labels, macro arguments | not run |
| A project dictionary entry (`english: by`, another Yiddish word) with `3.advanced(by: step)` | the entry does not touch the label of a library call; restored as `by`. Limit 5's first half not constructed |

**Wrapped members whose base name stays ASCII:** there are none (F4).

## Does it repair what it claims (item 2)

- My own programs: `drop(while:)` (call, trailing closure, compound name), `merging(_:uniquingKeysWith:)`,
  `truncatingRemainder(dividingBy:)`, `subdata(in:)`, `advanced(by:)`: same output, rows as expected.
- **The reading of labels.** One file with `x.zzq(<label>: 1)` for 1161 labels (every English word
  of the canonical and suggested lexicon, every label of the manifest's signatures, and
  `forKey`, `withURL`, `toHTML`, `atIndex2`, `uniquingKeysWith`, the keyword words): Mode C has the
  original label in all 1161, none wrong, none left Yiddish; 1158 rows for the 1158 labels that are
  not Latin in Mode B, each exactly once, `english`/`yiddish` right, the column at the label.
- **When it is not certain:** a Yiddish word without an entry, or with several. English→Yiddish
  never writes such a label from the compiled lexicon, so this needs hand-written Mode B: I replaced
  `בשעת` by `קװעטש` and `dividing־דורך` by `dividing־קװעטש` in a `.gikh` file: both labels stay as
  written, no row, no warning from B→C; the compiler refuses. Loud.
- `init` forms (§4.9 item 3), two files: `Item.init(id:name:size:)` with defaulted properties,
  `Outer.Inner.init(id:size:)`, `Box<Int>.init(id:value:)`, `Fail.init(errorDescription:code:)`,
  `Own.init(id:)` and `Own.init(name:)` declared in an extension (they keep their Yiddish labels),
  `self.init(id:name:)` inside those, a typed `Own.init`: same output, every row class
  `requirement`. `Self.init(id:name:)` is in the held tests.

## The report rows (item 3)

- Exactly once, position usable: see the 1161-label file above, and every probe.
- `scripts/examples/fallbacks.py` (unchanged, locked) run on a probe with three restored labels:
  `variadic 3/1, untranslated 3/3`; no "hidden English" line for `while`, `uniquingKeysWith`,
  `dividingBy` (they have rows), one for each base name (`drop`, `merging`, …) as before; and
  `class untranslated: task '' has no file tasks/-*.md`. As the implementer says, plus the
  misleading line of F5.
- The five apps: `to-hybrid … --fallback-report`, `target-facts`, `to-english` with the base tool
  and with this tool, `diff -r` of the two trees (everything the three commands wrote):
  no byte differs; no `untranslated` row in any app. B→A of each app equals the main checkout's
  `.mode-a/<app>/Sources`.

## The tests (item 4)

- The four active suites are byte-identical (`cmp`) to the held files as they stand.
- `mnkszspu`: the premise of the correction is right. On the base tool and on this one the
  program of `review-observation` under `--no-target-facts` is refused by the compiler
  (`type '״זאַך' has no member 'init(אײַדי:נאָמען:)'`, and the plain call
  `have 'אײַדי:נאָמען:', expected 'id:נאָמען:'`). The control pins "the conversions round-trip and the
  compiler refuses", which is what D-0159 item 3 says. It is stricter than the safety property
  (it would fail if the opt-out were ever improved to compile this program rightly); that is a
  matter for the day the opt-out changes.
- T0205 on the implemented code (filter `T0205|T0193|T0194`): M10, M14, M18, M23 of
  `0205-mutation-run.md` all killed (table below, O10 to O23).

## Mutation (item 6)

Filter W: `T0204|T0205|T0193|T0194|T0197|T0145|T0156` (86 tests). Filter N: `T0204|T0205` (27
tests); one run costs 2.5 to 3.5 minutes either way, so only the mutants marked W had the wide run.
Every mutation restored (`jj diff Sources` empty at the end).

| # | Mutation | Filter | Result |
|---|---|---|---|
| C0 | control: the rule returns an empty plan | W | **killed** (`modeCCompilesAndMeansTheSame` 7 cases, `theWrappedMemberBesideItKeepsItsYiddishForm`, `throughTheTwoStepsToo`, `withoutTargetFactsToo`) |
| R1 | no stand-back for a dictionary-2 base name | W | survives (no effect today, F4) |
| R2 | no stand-back for a type of the file (`x.T(a:)`) | W | **survives** |
| R3 | the file's own functions and payload cases not read | W | **survives** (in one command the facts carry the file's members; the difference is the opt-out, local functions and payload cases of the file) |
| R4 | the target's `own-member` functions not read | N | killed (`control_ownDeclarations…`, both) |
| R5 | compound name: stand back for any own function of the name, whatever its labels | N | **survives** |
| R6 | call: stand back for any own function of the name | N | killed (`modeCCompilesAndMeansTheSame`) |
| R7 | no stand-back for `own-case` | W | **survives** |
| R8 | `own-case` stands back even when a function of the name explains it | W | **survives** |
| R9 | bare calls restored too (member-form restriction off) | N | killed (`control_ownDeclarations…`) |
| R10 | the rows have class `variadic` | N | **survives** (the suites do not pin the class, as they say) |
| R11 | no ASCII test of the base name | N | killed (T0204_2, three tests) |
| R12 | no keyword branch (the label goes through the readings) | N | survives; probably equivalent (the lexicon reads the keyword words the same) |
| R13 | a trailing closure not counted | N | **survives** |
| R14 | `canCall` skips no parameter (defaults) | N | **survives** |
| R15 | compound names of members not visited | N | killed |
| R16 | §4.9 item 3: no `self.init(…)` | W | **survives** |
| R17 | §4.9 item 3: no compound name `T.init(a:b:)` | N | killed (`theNameHasTheLabelsOfTheCall`, `modeCCompilesAndMeansTheSame`) |
| R18 | a label with several dictionary readings takes the first | N | **survives** |
| R19 | a reading with issues is taken as certain | N | **survives** |
| R20 | labels of further trailing closures not read | N | survives |
| R21 | several unlabelled arguments for one parameter not allowed | N | **survives** |
| R22 | `own-member` lines of kind `init` and `var` read as functions | W | survives (a `var` signature has no `(`; an `init` has an empty base name: equivalent) |
| R25 | payload cases of the file not read | N | **survives** |
| O10 | 0205 M10: R1 does not read `extensionPropertySet` | T0205+ | killed (6) |
| O14 | 0205 M14: §4.16 does not read `tupleLabelSet` | T0205+ | killed (2) |
| O18 | 0205 M18: facts text, the two kinds in the other order | T0205+ | killed (2) |
| O23 | 0205 M23: tuple labels added to the extension members | T0205+ | killed (3) |

23 mutants of the new code besides the control: 6 killed, 17 survive, of which R1, R12, R22 are
without effect. **What the held tests do not hold:** every stand-back condition except "the target
declares the function with labels the call can be a call of" in its simplest form. No test has an
own member with a default left out, a trailing closure, a variadic, an own compound name beside a
library one of the same base name, an `own-case`, a type of the file after a dot, `self.init`, or
an uncertain reading; none pins the class. My probes show the code right in each of these except
F2. They guard loud cases only (a wrong stand-back or a missed one is refused by the compiler,
inside one target), so this is a wish for tests, not a blocker; R10 (the class, which is what makes
an app fail its fallback check) and R16 deserve one each.

## The eight choices (item 5)

1. **Repair in B→C.** Sound inside one target with the facts: I found no silent case there.
   Not sound across modules or under the opt-out: F1. The report's "I found no program for which
   this is unsound … inside one target" is true as worded; "except limit 4's last sentence" is F1.
2. **Member forms only.** Sound; forced by `T0145_2` as said (R9 shows bare forms break the own
   controls). Bare forms stay refused, loud (task 0207).
3. **No new facts line.** Sound for what it claims; its price is F3's first case, loud.
4. **"Labels the call could be a call of".** Sound in direction (stands back, loud). One hole: F2.
5. **Readings as B→A without a project dictionary, only when certain.** Sound: 1161 of 1161 labels
   right; the uncertain case is loud.
6. **Class `untranslated`, task from the manifest (empty).** Sound; F5.
7. **`self.init(…)` in an extension.** Right in my probe; untested (R16).
8. **Off without the compiled data.** Sound: `to-hybrid`, `transpile-for-build`, `compile` all
   build their dictionaries with `CompiledBibliotek.modeCDictionaries` (read); only `gikh verify`
   and hand-built dictionaries are without it.

**Limit 1:** loud, confirmed. **Limit 4:** loud except its last sentence, which is F1 and is no
longer "not constructed"; its `callAsFunction` item did not compile before either.

## Regressions (item 7)

- `swift test`, whole suite, before any mutation: `1181 tests in 169 suites failed after 232.733
  seconds with 76 issues`; 21 failing tests, all in the seven `T0157_*`/`T0158_*` suites.
- `swift build -Xswiftc -warnings-as-errors`: `Build complete!` (also after touching the two
  changed rule files).
- `gikh verify Examples`: `verified 47 files: no problems`.
- Apps: see "The report rows".
- No file under `scripts/`, `Spikes/`, `lexicon/`, `bibliotek/`, `Examples/` or `Tests/tests.lock`
  changed since `a387fab4`; under `Tests/` only the five held files and their four copies are new.
- `python3 -I scripts/testlock.py verify`: 10 problems, exactly the nine new files `not locked` and
  `commit ab3683480 changes test files together with non-test files`. Nothing else.
- The earlier review's F3 (stale comments): corrected in `ModeBParser.swift` (`NameUse`,
  `keywordSpelling`) and in `docs/mode-b-lexer.md` decision-record item 2 (read).
- No unexplained failure; nothing went to `evidence/spurious/`. No command was refused.

## Not done

Operators with labels, macro arguments, `#selector` compiled, `gikh compile` itself, the build
plugin, an app build, GUI checks. The wide filter for the mutants marked N.

## What must change before merge and lock

1. **F1(a) may not go in as "not constructed".** Either it is closed, or it is recorded as a
   decision for the user (DECISIONS.md, tentative, with a QUESTIONS.md entry) with the program
   above, §4.18 limit 4 rewritten to say that it happens and how, and a held test by the tests
   lane that pins the two-module program, so that the day it is closed is seen. Ways to close it
   that I see, none checked: give a target the `own-member` and `own-case` facts of the project's
   modules it depends on; or let the rule stand back in a target that imports a module the library
   does not know (loud again there, as before the rule). I recommend closing it: the defect this
   task repairs was loud, and this trades it, in a project of two modules, for a silent one.
2. **F2:** `canCall` accepts further unlabelled arguments after a labelled parameter (it may be
   variadic), with a test.
3. §4.18 limit 4: `callAsFunction` taken out of "compiled before"; F1(b) named under the opt-out
   (the implementation report's "loud" for the opt-out is not always true); F4 said in the text.
4. Wanted, not blocking: tests for R10 and R16, and for the stand-back conditions listed under
   "Mutation".

VERDICT: APPROVE WITH CHANGES
