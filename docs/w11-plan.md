# W11 plan: the first fallback-reduction pass

Written by the W11 tests-first and planning lane on 2026-12-16, before any W11 implementation, at
`222ea54c` (146 of 167 checks, 87 %). Sources: `gikh-handover.md` (W11, Task files, Tests, GUI checks),
`gikh-design_5.md` ("B→C in stages"), `docs/b-to-c.md` §4 (§4.11 the fallback report), DECISIONS.md D-0127,
D-0140, D-0164, `evidence/W07/design-report.md` §2 (E7 to E18) and §5, `scripts/examples/fallbacks.py`
(W09x.10), the 17 tasks with `kind = "fallback"` and the open tasks about English left in Mode C.

W11's checks: **W11.1** every `fallback` task is `done` (the fallback removed, evidence shows Mode C without
it) or `wontfix` (a minimal reproducer plus the compiler error that shows Yiddish is impossible there);
**W11.2** the English names in every example's generated Mode C are recorded before and after, per class,
in `PROGRESS.md`, after ≤ before; **W11.3** every earlier check passes.

---

## 1. Baseline (the "before" of W11.2)

### 1.1 What is counted

An **English name in Mode C** is one row of the app's fallback report, made by the tool itself:

    GIKH_EVIDENCE_OUT=<a directory outside the tree> bash scripts/examples/check-10.sh <app>
    # which runs: gikh to-hybrid Examples/<app>/Sources -o <work>/c --fallback-report <work>/f.tsv

The report needs no further definition: check W09x.10 (`scripts/examples/fallbacks.py`, D-0140) already proves
that its rows are **exactly** the Latin-letter tokens of the app's Mode C, read by an independent tokenizer,
outside these, which are not names:

| Left out | Why it is not an English name |
|---|---|
| The English side of the compiled keyword table (`struct`, `init`, `some`, `true`, `self`, …) | Swift's own syntax. Mode B writes it in Yiddish; the lexer maps it back. A keyword's word **is** counted where it stands as a name: after `.` (except `self`, `Type`, `Protocol`, `init`) and as an argument label (D-0140) |
| String text, comments, regex and numeric literals | The program's data, the same bytes in Mode B. They are not identifiers the compiler or debugger shows as names |
| `#sourceLocation` lines | Generated directives holding the `.gikh` path |
| Import lines | Mode C imports the Yiddish wrapper modules (`import _גיך_ו_י`); `module` entries are not fallbacks (b-to-c §4.11) |
| `_GikhImplicitImports.swift` | Written by the plugin, not made from a `.gikh` file |
| `_` | The wildcard |

The app's own identifiers are Yiddish in Mode B (W09x.5) and stay Yiddish in Mode C (b-to-c §3.1), so any own
name left English would be a hidden name and fail W09x.10. **Unit:** per app and class, *occurrences* (rows)
and *distinct* English names, written `occurrences/distinct` as in the W09 table; the column `all` sums the
occurrences and counts distinct names over all classes. "Before" and "after" are counted by the same command.
W11.2 requires after ≤ before for **both** numbers in every cell.

### 1.2 The numbers

Taken at `222ea54c` (jj change `yxvupvyz`), 2026-12-16T14:25Z; all five W09x.10 runs passed, and the counts
equal PROGRESS.md's W09 table. Machine-readable: `evidence/W11/baseline/counts.tsv` (SHA-256 pinned in
`scripts/w11/w11.py`), the reports `evidence/W11/baseline/<app>/fallbacks.tsv` (paths made relative), the run
logs `…/<app>/check-10.log`, and the 17 fallback tasks of that moment `evidence/W11/baseline/fallback-tasks.txt`.
Classes with 0/0 in every app (override, variadic in three apps, untranslated, unsupported, selector,
implicit-name) are left out of this table, not of the file.

| App | requirement | enum-case-pattern | variadic | macro | macro-argument | builtin-label | tuple-label | attribute | key-path | **all** |
|---|---|---|---|---|---|---|---|---|---|---|
| cli | 14/3 | 0/0 | 16/2 | 1/1 | 0/0 | 0/0 | 0/0 | 0/0 | 2/2 | **33/8** |
| swiftui | 24/6 | 0/0 | 0/0 | 15/3 | 0/0 | 2/1 | 1/1 | 1/1 | 1/1 | **44/13** |
| charts | 18/3 | 0/0 | 0/0 | 13/3 | 0/0 | 5/1 | 0/0 | 0/0 | 0/0 | **36/7** |
| swiftdata | 10/2 | 0/0 | 3/3 | 40/11 | 15/7 | 0/0 | 0/0 | 0/0 | 8/3 | **76/26** |
| viewer | 17/9 | 1/1 | 0/0 | 4/3 | 0/0 | 0/0 | 0/0 | 0/0 | 3/2 | **25/15** |
| **five apps** | 83 | 1 | 19 | 73 | 15 | 7 | 1 | 1 | 14 | **214** |

What the 214 are, by English name (occurrences over the five apps): `State` 38, `body` 33, `id` 22,
`print` 15, `configuration` 9, `Predicate` 7, `keyPath` 7, `run` 6, `Query` 5, `modelContext` 5, `main` 5 (one
`@main` per app), `localizedStandardContains` 5, `isEmpty` 4, `sort` 3, `Observable` 3, `Model` 3, `dismiss` 3,
`unique`, `terminator`, `Relationship`, `layoutDirection`, `inverse`, `deleteRule`, `context`, `Attribute` 2
each, and 25 names once each.

### 1.3 Experiments made for this plan (`evidence/W11/spikes/`, SDK 27.3, no build of the apps)

- **S1. A Yiddish macro declaration that names Apple's implementation expands to the same code.**
  `M2.swift` declares `״צושטאַנד`, `״באַאָבאַכטבאַר`, `״פּרעדיקאַט`, `״מאָדעל`, `״אָנפֿרעג` as
  `#externalMacro(module: "SwiftUIMacros", type: "StateMacro")` and so on, **beside** typealiases of the same
  names (as SwiftUI has `struct State` and `macro State`): the attribute resolves to the macro.
  `-dump-macro-expansions` of `qen.swift` (English) and `qyi.swift` (Yiddish) are identical once mangled
  names (which contain the macro's name) are normalised: `macros-expansion-diff.txt`. This confirms and
  extends E9/E10 of the W07 design report to `@State` in SDK 27 (E17: the typealias alone reaches the old
  property-wrapper struct; the macro does not).
- **S2. The expansion copies argument labels.** `@״אָנפֿרעג(סאָרטירן: \Item.name)` expands to
  `.init(סאָרטירן: \Item.name)`: it needs a Yiddish-labelled `Query` initializer. The library has
  `Query.init(פֿילטרירן:סאָרטירן:סדר:טראַנזאַקציע:)`; the spike's own module had none, hence its one error.
- **S3. SwiftData's model macro reads its member attributes by name.** A Yiddish `@״אַטריבוט(.unique)`
  under English `@Model` compiles, but the metadata is `nil` where English gives
  `Schema.Attribute(.unique)`: `attribute-metadata.txt` (E14 again, now with SDK 27.3). Silent.
- **S4. A variadic cannot be forwarded with a parameter pack.** `func דרוקן<each T>(_ items: repeat each T, …)
  { print(repeat each items, …) }`: "error: cannot pass value pack expansion to non-pack parameter of type
  'Any'" (`variadic-pack.txt`). With E15 (`Any...` forwarding prints `[1, 2]`) no rename of `print` exists.
- `gikh bridge --missing-words` prints nothing; the manifest has no `reason: keyword-word` and no
  `reason: unsupported` item (only `unwrappedOverloads` with `gap: unsupported-feature` 6, `disfavored-original` 25).

---

## 2. Inventory

Columns: the class; the rows in each app (cli / swiftui / charts / swiftdata / viewer; "–" none); what removing
it takes; size (S ≤ half a day of one lane, M about a day, L more); the recommendation. `wontfix` names the
reproducer and the error the closing task records (§4, task 0228/0229).

### 2.1 The 17 fallback tasks

| Task | Class / what | Rows c/u/ch/d/v | What removing it takes | Size | Recommendation |
|---|---|---|---|---|---|
| 0059 | requirement: `View.body` | rows carry 0092: `body` 0/13/7/8/5 (with App's) | impossible: a forwarding member does not satisfy a requirement (E11); a shadow protocol cannot also stand for `View` in `some View` (design doc) | S | **wontfix**: `struct V: ״בליק { var גוף: some ״בליק {…} }` with `extension View { var גוף: Body { body } }` → "error: type 'V' does not conform to protocol 'View'" |
| 0060 | requirement: `App.body` | (in 0092's rows) | as 0059 | S | **wontfix**: the same with `App`/`Scene` → "does not conform to protocol 'App'" |
| 0092 | requirement (all: `body`, `id`, `run`, `configuration`, `errorDescription`, `content`, `path(in:)`, `animatableData`, `Index`, `makeNSView`, …) | 14/24/18/10/17 = 83 | impossible as above; `id` in memberwise labels follows the declaration. Some requirements have a default, so Yiddish compiles and is ignored (`configuration`, `run()`, `CodingKeys`: E16, task 0214) | S | **wontfix**: E16 `struct P: Identifiable { let אײַדי: Int }` → "type 'P' does not conform to protocol 'Identifiable'" |
| 0093 | override, `required init` | none in the apps | impossible (E16) | S | **wontfix**: `final class C: NSViewController { override func לאָדן־בליק() {} }` → "method does not override any method from its superclass" |
| 0094 | enum-case-pattern | –/–/–/–/1 (`success`) | impossible: no case can be added by extension; forwarded statics lose exhaustiveness and payload binding (E7, E8) | S | **wontfix**: E8 → "switch must be exhaustive"; E7 → "'let' binding pattern cannot appear in an expression" |
| 0095 | variadic: `print`, `terminator`, `ModelContainer(for:configurations:)` | 16/–/–/3/– = 19 | impossible as a rename (S4, E15). A reimplementation of `print` (join with `String(describing:)`) would remove 17 rows but is not a rename: the design says the library is renames only (question Q2) | S | **wontfix**: `variadic-pack.txt` (S4) |
| 0096 | untranslated: symbols missing words | none | nothing: `gikh bridge --missing-words` is empty for the selection (its own criterion) | S | **done**: evidence the empty `--missing-words` run and 0 rows |
| 0097 | unsupported: 6 overloads (`ForEach`, `List` over `Range<Int>`, `@_semantics` constant range) | none | no English is ever written for them; the unlabelled Yiddish call reaches the original through the typealias. Its criterion: `ForEach(0..<n)` written in Mode B builds | S | **done** with a compile test of `״פֿאַר־יעדן(0..<3) { … }` in Mode B (task 0230); the labelled form stays a documented limit |
| 0098 | macro: `State`, `Observable`, `Model`, `Query` (+ label `sort`), `Attribute`, `Relationship` (+ `deleteRule`, `inverse`), `Transient`, `@main`; macro-argument `cascade`, `nullify`, `unique` | 1/15/13/33/4 macro, 0/0/0/4/0 macro-argument | **removable for State, Observable, Model, Query** by Yiddish macro declarations in ביבליאָטעק (S1, S2): 38 + 3 + 3 + 5 + 3 = 52 rows. **Impossible for** `@main` (a built-in attribute, no declaration) and SwiftData's member attributes (S3: silent loss) | M (generator) | **task 0227** removes the four macros; then **wontfix** for the rest: `@הױפּט struct A { static func main() {} }` → "unknown attribute"; S3's expansion proof (`DIFFERENT:` under a decision, Q1) |
| 0099 | selector | none | impossible for Apple's methods (E18) | S | **wontfix**: `#selector(״אַפּליקאַציע.ענדיקן(_:))` → "argument of '#selector' refers to instance method … that is not exposed to Objective-C" |
| 0100 | macro-argument (`#Predicate` members) and the name `Predicate` | name: –/–/–/7/–; members –/–/–/11/– | the **name** is removable by a Yiddish macro declaration (S1; 7 rows, in 0227); the members are impossible: the macro accepts only functions it knows by name (E14), and a property through a wrapper is another key path | S | name in **0227**; then **wontfix**: `#״פּרעדיקאַט<Item> { $0.name.הײבט־אָן(מיט: "a") }` → "error: The … function is not supported in this predicate" |
| 0103 | keyword-word | none | nothing: no `reason: keyword-word` item (its own criterion) | S | **done**: evidence the manifest grep and 0 rows |
| 0107 | disfavored original (22 labelled overloads) | none | no English is written; the unlabelled Yiddish form works; the labelled form has no wrapper because a wrapper cannot rank below a disfavored original (D-0057) | S | **wontfix** with a reproducer of the ambiguity (a `@_disfavoredOverload` wrapper beside its disfavored original → "ambiguous use of 'init(_:action:)'"); if the compiler does not give that error, **done** like 0097 (the lane says which) |
| 0127 | attribute: `@escaping` (and `@autoclosure`, `@discardableResult`, `@Sendable`, `@unknown`) | –/1/–/–/– | impossible: compiler syntax, no declaration | S | **wontfix**: `func f(_ g: @אַנטלױפֿנדיק () -> Void) {}` → "unknown attribute" |
| 0128 | builtin-label `keyPath:` | –/2/5/–/– = 7 | impossible: the subscript belongs to every type; a library cannot extend them all | S | **wontfix**: `extension Any { subscript(שליסל־װעג k: …) … }` → "non-nominal type 'Any' cannot be extended" |
| 0129 | tuple-label `offset` | –/1/–/–/– | impossible: the labels are part of the type `(offset:element:)` | S | **wontfix**: `let t: (פֿאַררוקונג: Int, עלעמענט: String) = Array(["a"].enumerated())[0]` → "cannot convert value of type '(offset: Int, element: String)'" |
| 0168 | key-path components of library members | 2/1/–/8/3 = 14 | not a compile problem: the Yiddish key path compiles and names the wrapper's property, which is **another key path** (unequal, no `MemoryLayout` offset, no KVC string: D-0127). 11 of the 14 are `@Environment(\.x)` / `.environment(\.x, …)` | S | **wontfix** on a behaviour proof: `\Character.isWhitespace == \Character.איז־פּוסטרױם` prints `false` (`DIFFERENT:` under a decision, Q1) |

### 2.2 Other open tasks about English names in Mode C

| Task | What | Effect on the counts | Recommendation |
|---|---|---|---|
| 0214 | Names Swift needs in English (custom `main`, `CodingKeys`, ArgumentParser option names, SwiftData model names) are silently translated | its fix **adds** English (new fallbacks) | **defer past W11's tag** (it would break W11.2's after ≤ before); D-entry with the reason (Q3) |
| 0226 | Key paths that name a wrapper: decide the root from the index store | its fix **adds** `key-path` rows (cli `TextStatistics:44`, charts `WeatherStore:74`) | **defer past W11's tag**, same reason (Q3) |
| 0220 | `ArgumentHelp` has no wrapper | none today (the cli avoids the form) | not W11; W12 backlog |
| 0221, 0219, 0185, 0160 | Resolution parity (CGFloat, statics, known-differences lists) | none: these are about which declaration Mode C reaches, not English names | not W11 (0185 is the user's long-term goal; 0227 must not add entries to the lists, §4) |
| 0216 | An English caller reaches a library member by its English name | none (English `.swift` files are not Mode C of a `.gikh`) | not W11 |
| 0148, 0203, 0135, 0130 | Report-row and check follow-ups | none | not W11 |

---

## 3. The checks (written now; they fail honestly)

Logic in `scripts/w11/w11.py`; its self-test `scripts/w11/w11_selftest.py` (24 cases on made-up trees) runs
first inside W11.1 and W11.2, so a regression of the logic fails the check that uses it. New files only.

### 3.1 W11.1 (`scripts/checks/W11.1.sh`; no build, no GUI)

For every `tasks/*.md` with `kind = "fallback"`:

- Every id in `evidence/W11/baseline/fallback-tasks.txt` (the 17) still exists with `kind = "fallback"`: none
  closes by deletion or re-kinding.
- **done** is recognised by: (a) an existing evidence path `evidence/W11/…/<id>-*` (the task's own proof, e.g.
  the Mode C excerpt or compile log); (b) **no row with this task id** in the recorded after reports
  `evidence/W11/after/<app>/fallbacks.tsv` of all five apps (W11.2 proves those are today's); (c) dictionary 5
  (`bibliotek/macros-and-selectors.yaml`) no longer names the id. A done task that had no row at the baseline
  (0096, 0097, 0103) is passed on its evidence and printed as a NOTE for the reviewer.
- **wontfix** is recognised by: a non-empty `closed_reason`; an evidence reproducer (`.swift`/`.gikh` under
  `evidence/W11/`); an evidence output (`.txt`/`.log` under `evidence/W11/`) holding a command line
  `$ …swiftc… <reproducer>` and the compiler's line `<reproducer>:<line>:<col>: error: …`. **Silent cases**
  (no compiler error exists: 0168, S3) may instead hold a `DIFFERENT: …` line printed by the compiled
  reproducer (or the expansion diff), and then the `closed_reason` must cite a `D-NNNN` present in DECISIONS.md
  that accepts behaviour proofs (Q1). Without that decision such a task fails W11.1.
- Any other status fails.

Today: 22 problems (17 tasks open; no after reports).

### 3.2 W11.2 (`scripts/checks/W11.2.sh`; builds gikh, no GUI, ~2 minutes after the first build)

1. Runs W09x.10's helper `scripts/examples/check-10.sh <app>` for the five apps with
   `GIKH_EVIDENCE_OUT` in a temporary directory: the report is made by the tool, its rows are proven to be all
   the English of Mode C (nothing hidden), and every task id is a fallback task.
2. The baseline `evidence/W11/baseline/counts.tsv` must have the SHA-256 pinned in `w11.py` (evidence/ is not
   locked, scripts/ is: a changed baseline is a reviewed lock change) and must equal the counts of the
   baseline reports beside it.
3. The recorded `evidence/W11/after/<app>/fallbacks.tsv` (paths from `Examples/` on) must equal today's
   reports row for row; otherwise "stale".
4. **after ≤ before** for every app, class and `all`, occurrences and distinct names; a class not in the list
   of W09x.10 fails.
5. PROGRESS.md holds between `<!-- W11-fallbacks:begin -->` and `<!-- W11-fallbacks:end -->` a table
   `| App | When | <14 classes> | all |` with the rows `<app> | before` and `<app> | after`, cells
   `occurrences/distinct`, equal to the baseline and to today. When it is missing or stale the check prints
   the table it expects, ready to paste.

Today: 6 problems (no after reports, no table); the counts themselves equal the baseline.

### 3.3 W11.3 (`scripts/checks/W11.3.sh`)

Runs every check `W00…W10` (160 today; not W11 or later) as its own process, as `check.sh` does, and sorts
each into PASS, FAIL, or **NOT RUN** (the last line begins `NOT RUN:`, lib.sh's house line for a GUI check
without `GIKH_GUI_LOCK`, with the screen locked, the display asleep or a permission missing). It passes only if
all pass. **With the screen locked** it does not wait and does not count those checks: it fails with
"every earlier check that needs no screen passes (N); M GUI checks NOT RUN, queued for an unlocked screen: …",
so a FAIL that is only the screen is told apart from a real one, and the GUI queue runs them when the screen is
unlocked (handover, GUI checks). To avoid a second full run, `GIKH_W11_3_LOG=<file>` reads a `check.sh --log`
file instead; it must have been written at HEAD with a clean tree (a run made with the screen unlocked and
`GIKH_GUI_LOCK` set gives the full result). Both modes were tried: the log mode on a made-up log (one NOT RUN →
the queued line; one FAIL → named).

Today W11.3 fails: the eight W09 screen checks and W10.1 to W10.6 do not pass.

---

## 4. The proposed cut, order and lanes

**What the cut removes:** 0227 alone takes the counts from **214 to about 155** (−59: `State` 38,
`Predicate` 7, `Query` 5, `sort` 3, `Observable` 3, `Model` 3). Expected after, per app: cli 33 (unchanged; its
English is `print`, requirements, `@main`, two key paths), swiftui 30, charts 24, swiftdata 46, viewer 22.
Everything else in §2.1 is impossible by the compiler or by meaning, and closes as wontfix with a reproducer.
That is the most reduction for the least risk: one generator feature with a mechanical proof (identical
expansion), no change to resolution.

**Order (two lanes at a time, one library writer):**

| Step | Lane A (library writer) | Lane B (no library, no B→C change) |
|---|---|---|
| 1 | 0227 tests first (its own subagent): expansion-equality fixtures for the five macros, B→C fixtures (Mode C keeps the Yiddish macro name; `#״פּרעדיקאַט` keeps its members English), the expected W09x.10 rows | 0228: wontfix reproducers with compiler errors (0059, 0060, 0092, 0093, 0094, 0095, 0099, 0127, 0128, 0129, and 0107's attempt) |
| 2 | 0227 implementation (generator emits the macro declarations; dictionary 5's entries for the five macros changed; B→C; W09x.10 table and known-differences checked) | 0229 after the decision Q1: behaviour proofs (0168, 0098's and 0100's remainders) |
| 3 | review of 0227 (one round, D-0164) | 0230 (after 0227 merges): 0096, 0097, 0103 closed done; after reports recorded; PROGRESS.md W11 table; W11.1 to W11.3 run |

**Risks of 0227, written into its task:** (1) W09x.11 (SIL parity) may see the mangled names of macro-made
peers differ (`…5StatefMp_…` against the punycode of `״צושטאַנד`) and base64 strings that encode them; if so, a
normalisation rule goes through its own tests-first lock change, never a known-differences entry (task 0185).
(2) `@State`'s runtime storage is found through those base64 mangled names; the GUI apps' W09x.9 must be run
once the screen is free (the cli has no `@State`). (3) `Query`'s labelled overloads need the Yiddish-labelled
`Query` initializers the expansion calls (S2): declare a Yiddish macro overload only where that initializer
exists. (4) The library must import the macro modules' declaring frameworks; `#externalMacro` finds the
toolchain's plugins (S1 used only the default plugin paths).

**Words:** none needed. Every name used (`״צושטאַנד`, `״באַאָבאַכטבאַר`, `״מאָדעל`, `״אָנפֿרעג`,
`״פּרעדיקאַט`, `סאָרטירן`) is already in dictionary 5 and the manifest. No candidate is proposed.

---

## 5. Open questions (recommended answers)

- **Q1. Silent impossibility.** W11.1's text asks for a compiler error; for key paths (0168) and SwiftData's
  member attributes (S3) Yiddish compiles and means something else, so no error exists. *Recommendation:* a
  D-entry that accepts, for these only, a reproducer whose compiled run (or expansion dump) prints
  `DIFFERENT: …`, cited in the task's `closed_reason`; W11.1 already enforces the citation. The alternative,
  keeping 0168 open, makes W11.1 unreachable.
- **Q2. `print`.** A Yiddish `דרוקן` that joins `String(describing:)` and calls `print` once would remove 17
  rows (cli 16, swiftdata 1) and print the same text, but it is a reimplementation, not a rename, and the
  library is renames only. *Recommendation:* wontfix (S4); ask the user only if they want the exception.
- **Q3. Fixes that add English.** Tasks 0214 and 0226 add fallbacks (correctness first), which W11.2 forbids
  against this baseline. *Recommendation:* schedule both after W11's tag, with a D-entry; if one must land
  earlier, re-take the baseline in a reviewed lock change (new `counts.tsv`, new pin) before W11's work starts,
  never after.
- **Q4. 0059 and 0060.** Their rows carry task 0092 (the manifest's `fallbackTasks`), so they have no rows of
  their own; the W04 fixtures name 0059. *Recommendation:* wontfix both with their own one-file reproducers;
  do not merge them into 0092 (the locked fixtures refer to 0059).
- **Q5. 0097, 0096, 0103 as done.** No English is ever written for them; their own criteria are met or nearly.
  *Recommendation:* done with evidence (W11.1 prints them as NOTEs so the reviewer reads that evidence), not
  wontfix: nothing is impossible there.
- **Q6. W11.3's cost.** It repeats every earlier check (hours). *Recommendation:* in a full `check.sh` run use
  `GIKH_W11_3_LOG` pointing at the log of the previous full run at the same commit, or accept the repeat; the
  check never treats a missing screen as a pass.

## 6. Handover state

Done in this lane: baseline, inventory, the three checks and self-test (not locked: the orchestrator locks
`scripts/w11/` and `scripts/checks/W11.*.sh`), tasks 0227 to 0230. Not done: nothing of the implementation.
