# Task 0227: the independent review

Reviewer: an independent subagent (claude-opus-5-5), workspace `.worktrees/rev0227`, working copy on the
implementer's last commit `luqrnoqw` (rebased on `attempt-003`). One round (D-0164). The change under review is
`jj diff --from attempt-003 --to luqrnoqw` (12 commits, 40 files).

Every "patched" run below used copies of the locked scripts with `lock-change.patch` applied, in the reviewer's
scratch directory, run against this workspace. The locked files in the workspace were never edited.

## 1. The lock change

### 1a. `sil_parity.py`: does the buffer-name mapping hide a real difference?

**How the rule works (read from the code).** The alignment pairs tokens by shape, and every word has the same shape
`W`. So inside an `equal` run, any word in Mode A pairs with any word in Mode C. The patch records a pair
`C word → A word` only when all of these hold:

- both are words and their texts differ;
- both stand right after a `@` punctuation token on the same source line, in the same aligned run.

The mapping is global over all files, and the first pair wins (`setdefault`). It is used in one place only: the
`@<name>`/`#<name>` slot of a macro buffer's demangled name in the witness comparison. The pairs never join the name
classes, and the resolution comparison (W09x.11) does not use them.

**Counter-examples, built and run.** Each is a one-file app compiled to canonical SIL exactly as the self-test does
(`xcrun swiftc -emit-sil … -wmo`, module `App`). A scratch library `L` declares:

- `״מאָדעל` with SwiftData's `@Model` roles and `#externalMacro(SwiftDataMacros, PersistentModelMacro)`, as the
  generator writes it;
- `״אַנדער`, the same implementation under another name.

A second library declares a different `״מאָדעל` that expands Observation's `ObservableMacro`.

| Case (Mode A `@Model final class Author` on line 2) | Unpatched | Patched |
|---|---|---|
| C: `@״מאָדעל final class ״מחבר` on line 2 | fail (5 witnesses, buffer name only) | **pass** |
| C: `@״אַנדער` on line 2 (other name, same implementation) | fail | pass (same expansion, so this is right) |
| C: `@״מאָדעל` moved to line 1 (not aligned) | fail | **fail** (fail-safe) |
| C: `@״מאָדעל` that is Observation's macro (a DIFFERENT macro of the Yiddish name) | fail (conformance tables differ) | **fail** |
| C: line-moved `@״מאָדעל`, plus an unanchored pair `(Model: 1)` / `(״מאָדעל: 1)` on another line | fail | **fail** |

Points examined:

- **A name that merely contains the mapped text.** The mapping is looked up with the whole `\S+` token (`dict.get`),
  so a name that only contains the mapped text is not renamed.
- **A difference outside the buffer name.** It is untouched: the requirement, the witness's normalised declaration
  and its line in the buffer are still compared.
- **The labelled and unlabelled overloads of `Query`.** They are one macro with one implementation, so the buffer
  name carries no overload. It did not before either.
- **A user's own macro of the Yiddish name.** Before the change, the buffer name never carried the macro's module
  either: an English `@Model` resolving to another module's `Model` was already invisible there. The patch removes
  only the spelling. To hide a difference now, a different macro implementation would have to:
  - sit at the same place of the same line;
  - make the same conformances;
  - witness every requirement by declarations of the same names on the same buffer lines.

  No pair of SDK macros does this. The one constructed (Observation's macro under the name `״מאָדעל`) fails on the
  conformance tables.
- **`#` is dead code.** `swifttok` reads `#Predicate` / `#״פּרעדיקאַט` as one `pound` token, never as `#` followed
  by a word. So the `#` half of the rule never fires, and a freestanding macro's buffer is never renamed. That is
  fail-safe: it cannot pass wrongly. It is untested and misleading, though (follow-up F1).

**Mutants**, run on the cases above and on W09.14's self-test (`known_differences_selftest.py`, patched copy):

| Mutant | Fixture cases | W09.14 self-test |
|---|---|---|
| M1: every macro name in a buffer name replaced by one constant ("map everything") | survives the aligned cases; **killed by** "line-moved" (passes wrongly) | **not killed** (all cases pass) |
| M2: key by Mode A's word, English → Yiddish ("other direction") | same results as the patch: an **equivalent mutant** (both buffer names end up equal either way) | not killed |
| M3: `@`/`#` anchor dropped | **killed only by** "line-moved + unanchored pair" (passes wrongly) | **not killed** |
| no mapping (the locked script) | killed by the positive case | n/a |

W09.14 kills none of the mutants: its fixtures have no macro. As the implementer says, the tests-first tests of this
rule are still owed. The cases the self-test must gain are below (§1c).

**Conclusion on `sil_parity.py`:**

- The rule cannot make W09x.12 pass on a program that witnesses differently.
- It can make the macro's *spelling* in a buffer name invisible, for any pair written at the same aligned place.
  That is wider than "the library's five macros" (the `@״אַנדער` case passes). Because the spelling never carried
  the macro's identity (module), this is not a new way to pass wrongly.
- **Not blocking.** Tightening it to the pairs of dictionary 5's `library-macros:` is follow-up F2.

### 1b. `t0227-expansion.sh`

- The change only finds the module directory the way `scripts/checks/W07.2.sh` does, and checks that
  `<library>.swiftmodule` exists.
- The locked script could never pass its library mode under swiftbuild, which has no `Modules/` directory. This is a
  defect of the locked script, not of the change.
- Nothing it compares moves. Results: §2.

### 1c. Owed tests-first cases for the `sil_parity.py` rule (W09.14's self-test)

The fixtures go in `scripts/examples/fixtures/parity-rules/macro/`:

- `lib/L.swift`: the generator's `״מאָדעל` declaration (roles of SwiftData's `Model`, same `#externalMacro`), with
  `import SwiftData`.
- `libw/L.swift`: `import Observation`, and `״מאָדעל` with Observation's roles and
  `#externalMacro(ObservationMacros, ObservableMacro)`.
- `a/Main.swift`:
  ```
  import SwiftData
  @Model final class Author {
      var name: String
      init(name: String) { self.name = name }
  }
  let t = (Model: 1, b: 2)
  ```
- `c/Main.swift`: the same lines with `import SwiftData; import L`, `@״מאָדעל final class ״מחבר`, the Yiddish own
  names, and the last line `let t = (b: 2, b2: 1)` in the same shape.
- `c-line/Main.swift`: as `c`, but `@״מאָדעל` moved to the end of line 1 and line 6 `let t = (״מאָדעל: 1, b: 2)`.
- `c-wrong/Main.swift`: as `c`, compiled against `libw`.

The cases (each `sil_parity.py witness`):

1. `a` vs `c` → exit 0, "Mode C witnesses every requirement as Mode A does". Kills "no mapping".
2. `a` vs `c-line` → exit 1, "macro @Model expansion" and "macro @״מאָדעל expansion" both in the output. Kills M1
   (map everything) and M3 (no `@` anchor).
3. `a` vs `c-wrong` → exit 1, "exists only in Mode A". A different macro of the same Yiddish name.
4. The report prints the recorded pairs (one line `macro names: ״מאָדעל→Model`). The self-test checks that the line
   holds that pair, and that it does not hold the unanchored tuple-label pair. This needs the one-line print of
   follow-up F2 in `sil_parity.py`.

I compiled and ran cases 1 to 3 against the patched copy, M1 and M3; the results are in the tables above.

### 1d. Was running patched copies from scratch fair?

**Yes.** The refusal stopped an *edit of the locked file in the workspace*. The implementer did not edit, replace or
redirect any locked file, and never ran a check through a copy and reported it as the check's result: the README
labels every such run "with the patch, from copies". So the copies are how a proposed lock change is evaluated before
the orchestrator applies it, not a workaround. The reviewer did the same.

## 2. Same expansion?

### 2a. `t0227-expansion.sh`, patched copy (`GIKH_ROOT=<this workspace>`)

Exit 0 after 24 s. All six pairs are equal:

| Pair | Normalised lines equal |
|---|---|
| state | 67 |
| observable | 128 |
| model | 138 |
| query | 112 |
| query-sort | 112 |
| predicate | 157 |

These are the implementer's numbers.

### 2b. Beyond the script: one program in the apps' forms, English and Yiddish, compiled and run headless

Two `main.swift` programs, line for line the same except the five names, were compiled against this workspace's
library (`-I`/`-L …/Products/Debug -lביבליאָטעק`). The forms covered:

- `@Model` with `@Attribute(.unique)`, `@Relationship(deleteRule:inverse:)` and `@Transient`;
- `@Observable`, with a nested observable;
- `@State`, three ways: with a default value; private and optional with no value; with its value given in `init`
  through `_c = ״צושטאַנד(אָנפֿאַנגיק־װערט: c)`;
- `@Query`, three ways: plain; `(sort: \Book.title)`; `(sort: [SortDescriptor(\.rating, order: .reverse)])`;
- `#Predicate<Book> { book in book.rating > min && book.title.contains("a") }`.

The program does these things:

- prints the SwiftData `Schema`'s entity and property names;
- inserts and fetches with the predicate in an in-memory `ModelContainer`;
- runs `withObservationTracking` on the outer and the nested observable;
- builds the view.

**Results:**

- **Output identical.** Entities `Author [books, name]` and `Book [author, rating, title]`, the predicate's result,
  both observation callbacks, and the relationship count are the same in both programs.
- **The whole program's `-dump-macro-expansions` is identical** after `t0227_normalize.py`: 755 = 755 lines,
  `diff` empty.
- So `@״מאָדעל` gives the same entity names as `@Model`, and the schema is built headless.

### 2c. Diagnostics inside a Yiddish macro

The same planted errors were compiled in English and in Yiddish:

- `@State let`;
- `@Query(sort: \Book.nosuch)`;
- `#Predicate { b in b.nosuch > 1 }`;
- `@Model struct`.

**Every diagnostic is on the same line in both, and on the same token.** The columns differ only because they are
counted in UTF-8 bytes, and the Yiddish names are longer.

One wording issue: the SDK's own text still says `'@Model' cannot be applied to struct type …` and `@Model requires
an initializer …`, with only the `(from macro '״מאָדעל')` suffix in Yiddish. That text comes from the macro
implementation, and Gikh cannot change it (follow-up F4).

## 3. B→C

All runs use `gikh to-hybrid` (this workspace's build) with `--fallback-report`, and the result was typechecked
against the library.

### 3a. Mode B with all five, the other macros and the `Query` label sets

**The five.** All five are written in Yiddish with no `fallback` row:

- `@״מאָדעל`, `@״באַאָבאַכטבאַר`, `@״צושטאַנד`, `@״אָנפֿרעג`;
- `@״אָנפֿרעג(סאָרטירן:)`, `(סאָרטירן:סדר:)`, `(פֿילטרירן: #״פּרעדיקאַט…)`;
- `#״פּרעדיקאַט` in an attribute argument and in a `return`.

The members inside `#״פּרעדיקאַט` (`איז־לײדיק` → `isEmpty`) are written in English with a `macro-argument 0100`
row, as before.

**English and other macros.**

- An English `@State` written in Mode B stays `@State`.
- `@Attribute(.unique)`, `@Relationship(deleteRule:inverse:)`, `@Transient`: unchanged fallbacks of 0098, with the
  same rows.
- `@״סביבה(\.modelContext)`: the key-path row of 0168 is unchanged.
- `@main` is still in `macros:`, unchanged.

The Mode C typechecks.

**`@״אָנפֿרעג(סדר: .איבערקערן)` alone.** No `macros:` entry has these labels, so the name stays Yiddish, as it did
before the change. It fails to compile ("argument passed to macro expansion that takes no arguments"). That matches
English: `@Query(order:)` has no overload either.

**D-0178 item 2, the "ordered subsequence" rule.**

- The rule is consulted only when a `macros:` entry exists for the exact label text, and the only such entry is
  `Query(sort:)`. Its input is therefore always `[סאָרטירן]`.
- Dictionary 2 has exactly two `SwiftData.Query` initializers, `(filter:sort:order:transaction:)` and
  `(filter:sort:transaction:)`. Both have matching declared macros, with `sort:` (key path) and `sort:` (descriptors).
  The library also declares the optional-key-path overload.
- So with today's data there is no label set where the rule says yes and no macro accepts the call, nor the reverse.
- In general, the rule checks dictionary 2's initializers, not the macro overloads actually declared, and it does not
  check that the skipped labels have defaults. If a future `macros:` entry or initializer were added without its
  macro overload, a use could stay Yiddish and fail to compile. That would be a build failure, not a silent one
  (follow-up F5).

### 3b. A file's own declaration named like one of the five

The B→C text is untouched: an own `struct ״צושטאַנד` and an own `func ״אָנפֿרעג()` keep their names, and so does the
`@״צושטאַנד` that uses them (T0227_2 locks this).

The implementer's report, point 5, says "a project declaration of the same name shadows the library's as in Swift".
**That is not what Swift does.**

- I compiled `@propertyWrapper struct ״צושטאַנד` in the app, then `@״צושטאַנד var a = 0` with `import _גיך_ו_י`.
  The backing storage is `SwiftUI.State<Swift.Int>`, and the own wrapper's `init` never runs.
- The English control (an own `@propertyWrapper struct State` with `import SwiftUI`) is also `SwiftUI.State<Int>`.
- So the imported macro wins over the module's own wrapper type in both languages. Mode C behaves as Swift does.

Before the change, B→C wrote `@State` there, which reaches the same SwiftUI macro. So this is no regression, and it
touches no app: no app declares these names. But the claim is wrong, and a project wrapper named `״צושטאַנד` silently
gets SwiftUI's `State` (follow-up F3: correct the report's claim and BG §12.3's wording; consider a B→C warning when
a file declares one of the five).

### 3c. A module that does not import the framework

`אימפּאָרט ״יסוד` only, with `@״צושטאַנד`: the Yiddish name is written, and the compiler says
`t5.gikh:3:6: error: unknown attribute '״צושטאַנד'`, at the user's line.

Before the change, the same file failed with `unknown attribute 'State'`. It fails either way, and the message is
now in the user's language.

### 3d. Round trips and `gikh verify`

On the Mode B file with all five:

- `gikh fmt` then `gikh verify`: "verified 1 files: no problems".
- B → `to-english` → `to-yiddish`: equal to the original, except two lines that are expected:
  - the English `@State` I planted comes back as `@״צושטאַנד`;
  - a made-up word that held the keyword `איז` comes back as `is־אױס`.
- Mode A has `@Model`, `@Observable`, `@State`, `@Query(sort:order:)`, `@Query(filter: #Predicate…)`.
- `to-yiddish` of the Mode C itself returns the five as written, and turns the 0098 fallbacks back into Yiddish.
