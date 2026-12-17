# Task 0183: independent review of the implementation (the English-labelled twin, D-0139; D-0188)

Reviewer: rev-0183 (claude-opus-5-5), one round (D-0164). I wrote none of this change.
Reviewed chain: `pslsztnl … pxrrppqp` on `attempt-003`; review commits on top (`jj new pxrrppqp`).
Workspace: `.worktrees/t0183b`. Scratch outside the repository.

## Read

`evidence/W09/0183-impl-report.md`, `0183-count-gap.md`, `0183-tests-forward-report.md`, `tasks/0183-*.md`,
DECISIONS D-0139, D-0164, D-0179 item 6, D-0180, D-0183, D-0184, D-0188; the diff
`jj diff --from attempt-003 --to pxrrppqp Sources docs Tests` (CToB +8, ModeCFallbackContexts +188/−,
ModeCModels +18, ModeCWriter +79, T0183_6 +54, docs/b-to-c.md §4.7).

First reading of the code (to be checked by runs below):

- Twin planning (`FallbackContextRules.twins`): every `init` with a body directly in an extension (also inside `#if`
  clauses) with at least one first name that is a Yiddish label of any variadic `init` entry (first entry wins;
  not equal to its English). What is extended is not looked at, as D-0139 point 1 says.
- Twin text (`ModeCWriter.twinText`): the Mode C signature from the declaration's first token to the body's `{`,
  whitespace and comments folded to one space, entry labels replaced by English, `_` names generated
  (`gikh_p<n>`), `inout` → `&`, `@autoclosure` → `x()`, packs → `repeat each`; body `{ [try] [await] self.init(…) }`.
  An own variadic parameter gives `#error("gikh: …")`.
- Rule B: `T.self` and `(T)` recognised recursively in `libraryType`; the implicit `.init` refusal and its label removed.
- C→B: an inserted `fallback` entry with empty Mode B text, spanning more than its first token, preceded by `; `,
  is removed with the `; `.
- Model rule: no alias when the class name equals its ASCII name; no rename/forwarder for such a property.

## Runs and findings

All commands in the foreground under a wrapper that kills the process group at its limit (900 s for each filter).
The base tool is `attempt-003`'s four changed `Sources/GikhCore` files restored into a scratch copy of the package
(`swift build --product gikh`); the new tool is this workspace's `.build/debug/gikh`.

| # | run | result |
|---|---|---|
| 1 | `swift build` | complete (2.5 s, nothing to do) |
| 2 | `swift test --filter 'T0183'` | `Test run with 75 tests in 7 suites passed after 56.907 seconds with 5 known issues.` |
| 3 | `swift test --filter 'W07_6\|W09_6\|T0163\|T0164\|T0165\|T0104\|T0214\|T0227'` | `Test run with 162 tests in 15 suites passed after 10.935 seconds.` |
| 4 | `GIKH_T0214_SKIP_BUILD=1 scripts/w09/t0214-store.sh` | `PASS names`, `PASS fixed`, `t0214-store: passes` |
| 5 | the five apps, `gikh to-hybrid Examples/<app>/Sources -o … --fallback-report … --key-path-report …`, base and new, `diff -r` | IDENTICAL for cli (17 files), swiftui (19), charts (19), swiftdata (23), viewer (21): Mode C, `.gikhmap`s, both reports |
| 6 | `swift test list` | 1507 tests, 1507 distinct |
| 7 | 9 own twin programs + 1 reference program (point 1) | all print what the English prints (one is the expected `#error`); C→B byte-identical for every file |
| 8 | 3 model programs with Latin names + 3 un-annotated variants (point 2) | right output; `#error` of D-0183 point 10 for all three un-annotated variants; C→B identical |
| 9 | 1 hand-written look-alike of a twin (point 3) | C→B byte-identical; `gikh verify`: `verified 1 files: no problems` |

### 1. The twin (T0183_1…5, D-0139)

The five `known issue`s of run 2 are exactly D-0139's documented limits: `limit_…LibraryProtocol` (h01),
`limit_…LowerRankedOwnInitializer` (x16), `limit_…RequirementAndItsDefault` (x18), `limit_…UnrecognisedForms`
(x21), `limit_anInitializerDeclaredByAnEnglishModule` (m5). Nothing else. The 75 are T0183's 73 plus T0183_6's 2.

My own programs (scratch; English → `gikh to-yiddish` → `gikh to-hybrid` → `implicit-imports` → `swiftc -lביבליאָטעק`
→ run; then `gikh to-yiddish <Mode C file>` against the `.gikh`):

| program | English prints | Mode C prints | C→B |
|---|---|---|---|
| p1 own struct, init in body + extension `init(for:)` and `init(format:scale: = 2)`; `Box(…)`, `Box.init`, `.init`, `Box.self.init`, `(Box)(…)`, `t.init` through a metatype, `Box.init(for:)` as a function | `box 1 1 … fmt 12 fmt 18 12 18 box 8 [8] done` | same | identical |
| p2 class + `convenience init(for:)` in an extension, a subclass inheriting it, `.init` and `Sub.self.init` | `conv 1 101 … conv 4 104 done` | same | identical |
| p3 failable `init?(for:)`, throwing `init(configurations:)`, async `init(version:)`, `@autoclosure` `init(isStoredInMemoryOnly:)` | `Optional(4) nil Optional(5) nil 60 7 done` | same | identical |
| p4 `extension ModelConfiguration { init(for label: String) }` in ANOTHER file; `ModelConfiguration(for:)`, `.self.init`, `.init`, `(ModelConfiguration)(…)` | `own first own second own third own fourth done` | same | identical (both files) |
| p5 generic `Wrap<T>`: `init(for:)`, generic `init<U>(for:migrationPlan:)`, constrained `where T == Int` `init(format:)`, a call from a generic function | `wrap wrap 1 a plan 3! fmt 4 wrap 2.5 done` | same | identical |
| p6 `extension ModelContainer { convenience init(for:note:) throws }` through `ModelContainer.self.init`, `(ModelContainer)(…)`, plain, `.init` | `own a own b own d own e done` | same | identical |
| p7 own variadic parameter `init(for ns: Int...)` | `3` | refused at swiftc: `main.gikh:3:98: error: gikh: this initializer has a variadic parameter and an argument label of a variadic initializer of the library; Gikh cannot write its English-labelled twin: give it another label or make it a static factory` | identical |
| p8 own `convenience init(for:configurations:)` with the SAME labels as SwiftData's variadic one, non-variadic; calls with one and two configurations and with none | `1 own 2 3 done` | same (own for one, the framework's for two and none) | identical |
| p9 class whose own designated `init(for:)` is in the body, subclass extension `convenience init(for:extra:)` | `sub base for 3 base for 5 done` | same | identical |
| k1 references `ModelConfiguration.init(for:isStoredInMemoryOnly:)`, `ModelContainer.init(for:configurations:)` (task 0166's "label that comes out as `for`") | `done` | `done`; Mode C `….init(for:isStoredInMemoryOnly:)` | identical |

The `#error` (p7) is clear, names the remedy and stands at the declaration's Mode B line (line 3); the column (98)
is past the visible Mode B text, which is how every inserted text is mapped. The twin's text read by eye in p3,
p4, p8 (e.g. `init?(for s: ״שטריקל) { self.init(פֿאַר: s) }`, `init(version n: ״גאַנץ) async { await self.init(װערסיע: n) }`,
the autoclosure as `f()`): as `docs/b-to-c.md` §4.7 describes. No finding.

Not probed (not ordinary programs; would be loud at `swiftc` if anything): an `override` initializer in an
extension (Swift refuses overrides in extensions of non-`@objc` classes), two Yiddish spellings of one English label.

### 2. The model rule (D-0188 point 3)

Sound. Mode B programs made by hand from one English SwiftData program (two properties, a `#Predicate` and a
`SortDescriptor` on each, a tuple with the same labels, in-memory store):

| variant | Mode C | output | report rows `model-name` |
|---|---|---|---|
| m2 model `Item` (Latin), property `count` (Latin), `טיטל` (Yiddish) | `class Item {` no alias; `var count` untouched; `var title: …; var טיטל: … { get { title } set { title = newValue } }`; predicates and sorts `$0.title`, `\.title`, `$0.count`, `\.count`; `init` assigns `self.title = טיטל` | `[1, 3] ["c", "b"] 5 x done` (the English's) | 7, all `title`/`newValue`; none for `Item` or `count` |
| m3 model `״זאַך` (Yiddish), `count` Latin, `טיטל` Yiddish | `class Item … }; typealias ״זאַך = Item`; `count` untouched; `title` + forwarder | same | 11 (`Item` ×4, `title`/`newValue`) |
| m4 model `Item` Latin, both properties Yiddish | renamed + forwarders, no alias | same | as m2 for both properties |

C→B identical for all three. Task 0214's F1 (an un-annotated stored property stops the build with a message)
still holds: `var צאָל = 0` in a Yiddish model (u1), `var count = 0` in a Yiddish model (u2) and in a Latin model
(u3) all stop at `swiftc` with `main.gikh:4:…: error: a stored property of a SwiftData model needs a type annotation
in Gikh (D-0183 point 10)`. (For the Latin property the `#error` is not strictly needed; it is loud and the
diff does not touch that loop; no finding.) Runs 3 and 4 (T0214, T0227, the store script) and the swiftdata app's
byte-identical Mode C (run 5) hold.

### 3. C→B removal (D-0188 point 2)

The branch requires a source-map entry of kind `fallback`, empty Mode B text and more than one token after `; `;
text the user wrote has a non-empty Mode B text, so it cannot match. Tried: p1's declaration line with
`; שאַפֿן(צ: ״גאַנץ) { זיך.שאַפֿן(פֿאַר: צ) }; שאַפֿן(⁦for⁩ ⁦n⁩: ״גאַנץ, ⁦x⁩: ״גאַנץ) { זיך.שאַפֿן(פֿאַר: ⁦n⁩) }` written
by hand after the twinned initializer's `}`: Mode C has the twin between them, C→B gives the `.gikh` back byte for
byte, `gikh verify` reports no problem. (My first attempt wrapped a Yiddish letter in a Latin isolate; C→B gave
back the canonical form without it, which is the normal behaviour for a non-canonical input, not this branch.)

### 4. Tests

Runs 2 and 3. The implementer's whole-suite line (1507 tests, 5 known issues) is quoted in the report; no log of
that run is committed, so I could not check it from a log. Run 6 lists exactly 1507 tests, which agrees with it.

### 5. The apps

Run 5: all five byte-identical (Mode C, maps, fallback and key-path reports), base vs new. No `.7`–`.12` check run
(no Mode C changed; the screen is not mine).

### 6. The count gap

From run 6, each test mapped to the file that declares its suite: T0189 39, T0204 13, T0205 14, T0206 38,
T0210 31, T0211 17, T0213 13, T0222 9 (174), exactly as `0183-count-gap.md` says. The 58 count files sum to 1333;
1333 + 174 = 1507. Every existing count file (31 groups, the multi-task files `T0146-T0155`, `T0157-T0158`,
`T0163-T0165`, `T0186-spelling` = T0186 6 + T0187 5, `T0193-fixes` = T0193 8 + T0194 6 + T0197 14 included) matches
the listing exactly; `T0183` 73 + `T0183-impl` 2 = 75 listed.

Form of a count file: `scripts/test-counts/<any name>` holding one non-negative integer and a newline
(`printf '39\n'`; `od -c scripts/test-counts/T0183` is `7 3 \n`). `scripts/checks/W00.7.sh` reads every file in the
directory, requires `^[0-9]+$` (after `$(cat)`, which drops the newline), sums them, and compares the sum with
`Test run with N tests … passed` of `swift test -Xswiftc -warnings-as-errors`. The house naming is `T<task>` or
`T<task>-<batch>`; so the eight files are `T0189`, `T0204`, `T0205`, `T0206`, `T0210`, `T0211`, `T0213`, `T0222`
with the numbers above. `T0183-impl` (2) already exists; nothing else is needed for this change.

### 7. Superseded tasks

- **0163: agree, covered.** T0163_1/T0163_2 green (run 3); T0183_3 (34 tests) green; my p4, p6, p8 (own
  initializers on SwiftData types in this and another file) print the English's output.
- **0166: agree, covered.** `T.init`, `M.T(…)`, `M.T.init`, reference: `T0183_2.theFormsRuleBHadAreKept` green;
  `T.self.init` and `(T)(…)` new and right (p4, p6); the "label that comes out as `for`": k1 gives
  `….init(for:isStoredInMemoryOnly:)` and compiles.
- **0137: agree, not covered.** It is the memberwise rule for the program's own types (`self.init(…)` reaching a
  memberwise initializer, Mode C keeping the Yiddish labels); this diff does not touch `ModeCRequirements`/
  memberwise code. My p1/p3 use `self.init(n:)`/`self.init(v:)` with Latin property names, which say nothing about it.

## Findings

Blocking: none.

Follow-ups (not blocking, D-0164):

- **N1** `docs/b-to-c.md` (the SwiftData model names section, the list ending "C→B: the alias and each forwarder…")
  does not say D-0188 point 3. Exact diff:

```diff
 - **C→B:** the alias and each forwarder are one source-map entry with an empty Mode B text, dropped whole.
+- **A name that is already its ASCII name** (a model or stored property written in Latin in Mode B) is neither
+  renamed, aliased nor forwarded (D-0188 point 3): the alias or forwarder would redeclare it.
```

- **N2** The whole-suite claim has no committed log; the next whole run (W00.7 after the count files) settles it.

VERDICT: APPROVE
