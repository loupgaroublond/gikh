# Task 0116: independent review (reviewer-0116)

Reviewer: reviewer-0116 (claude-opus-5-5). I wrote none of task 0116 and none of its tests. I
reviewed commit 6eaa06ac (change vnytusvk). Its diff against its parent touches seven files under
`Sources/`, `docs/tooling.md`, `DECISIONS.md` (D-0081) and the implementation report.

I worked in a jj workspace, `.worktrees/review-0116`, at 6eaa06ac. I ran my probes as small files
in scratch (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-0116/`), indexed them with
`xcrun swiftc -index-file` the way `W08R_2` does, and fed them to the workspace's `gikh` binary.

- In the repository I wrote only this file.
- I added nothing under `Tests/`.
- My only jj writes were the `workspace add` and `workspace forget` the brief asked for.

## 0. Summary

- **Nothing was bent.**
  - The lock verifies.
  - `canonical.yaml` has the required hash.
  - The diff touches no file under `Tests/`, `scripts/`, `Spikes/` or `lexicon/`.
  - No added source line names a fixture or a test, apart from two comments.
- **Tests.** The build is clean with warnings as errors. Of 736 tests, the only failures are the 5
  expected `W07_10_` tests. The 127 `W08_`/`W08R_` tests and the 22 `T0104_` tests pass.
- **F2, F3, F4, F5 and F9 hold** against my own inputs. F5's kind-19 rule survived every real
  property use I could think of. Each one carries `read` or `write`, including:
  - key paths, `KeyPathComparator`, `#keyPath`, `#selector(getter:/setter:)`;
  - `@Environment(\.x)` and `.environment(\.x, …)`;
  - `$state.x` dynamic member lookup and `#Predicate`;
  - `inout`, optional chaining, pattern bindings.

  Only memberwise labels are bare.
- **F1 has two remaining holes.** In both, the audit drops an initializer row even though the call
  spells an English label (R1, R2). Both should be fixed before W09 uses the audit as evidence:
  - a first trailing closure that starts on the next line (D-0081 item 5);
  - a callee written with type sugar, `[Int](repeating:count:)`.
- Smaller points:
  - F3's refusal is not exactly A→B's rule (R4).
  - Three docs sentences need a fix (R5, R6).
  - The scan has the same sugar gap as the audit (R3).

## 1. Commands and results

```
$ jj workspace add .worktrees/review-0116 -r 6eaa06ac --name review-0116
$ df -h /System/Volumes/Data                    # 15 GiB free at start, 20 GiB at the end
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (300.62 sec)                     exit=0
$ python3 -I scripts/testlock.py verify
lock: 727 locked file(s) verified
$ shasum -a 256 lexicon/canonical.yaml
8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e  lexicon/canonical.yaml
$ jj diff -r 6eaa06ac --name-only | grep -E '^(Tests|scripts|Spikes|lexicon)/'
(nothing)
$ NO_COLOR=1 swift test --skip-build
✘ Test run with 736 tests in 101 suites failed after 7.496 seconds with 25 issues.
```

The five failing tests (log `…/reviewer-0116/test-full.log`) all live in
`W07_10_{Autoclosure,FormArguments,ConstantRange}.swift`:

- `aForwardingCallThatDoesNotPassItsOwnParametersIsRefused(_:)`;
- `anAutoclosureIsNotATrailingClosure(_:)`;
- `theRunWritesExactlyTheSixWrappers()`;
- `theSDKsAttributeAloneMakesAnOverloadUnsupported(_:)`;
- `theUnattributedRangeInitializerIsWrittenAsAForwardingWrapper()`.

Nothing else fails. This includes the T0104 tests, which the implementation report listed as
failing; task 0104 has merged since.

```
$ NO_COLOR=1 swift test --skip-build --filter '\.W08R?_'
✔ Test run with 127 tests in 21 suites passed after 2.777 seconds.
$ NO_COLOR=1 swift test --skip-build --filter '\.T0104_'
✔ Test run with 22 tests in 3 suites passed after 0.164 seconds.
```

**Hard-coded answers.** I grepped the added lines of `Sources/` for `W08R`, `Fixture`, `Box`,
`NoteTool`, `Capsule`, `Menu`, `Pair`, `uniqueKeys`, `CGPoint`, `65540` and the fixture words
`פֿונקציע`, `קריגן` and `שאפן`. The only matches are two lines of the comment above the F5 rule.

**What I did not run.**

- W08.2 and W08.3: `scripts/checks/W08.*.sh` do not exist at this commit.
- W08.1 and W08.4.

## 2. Each finding, beyond the locked tests

### F1: audit initializer rows. Mostly holds; two holes (R1, R2)

**Probe.** `f1/proj/src/v.swift` is Mode C: its first line is
`#sourceLocation(file: "src/v.gikh", line: 1)`. It is indexed with
`swiftc -index-file … -module-name App -index-store-path ../build/store`. Then:

```
gikh audit --compiled proj --project proj --config config.yaml \
  --manifest Tests/Fixtures/W08/audit/manifest.yaml --macros Tests/Fixtures/W08/audit/macros-and-selectors.yaml --cache cache
```

The config has `groups: []`, so every use is a row. The physical lines that matter:

```swift
 7            Button
 8            {
 9                print("a")
10            }
11            label: { Text("next-line first closure") }
12            Button(role: nil) { } label: { Text("control") }
13            Text(String(describing: Dictionary([("a", 1)], uniquingKeysWith: { a, _ in a })))
15            Text(String(describing: Dictionary([(String(describing: #/"/#), 1)], uniquingKeysWith: { a, _ in a })))
16            Text(String(describing: Set<Int>.init(minimumCapacity: 2)))
17            Text(String(describing: Array<Int> /* c */ (repeating: 1, count: 2)))
18            Text(String(describing: [Int](repeating: 1, count: 2)))
22 let s: Set<Int> = .init(minimumCapacity: 3)
23 let d = Dictionary<String, [Int]>(
24     uniqueKeysWithValues: [])
25 let t = Dictionary<String, Int>(uniqueKeysWithValues: [("\u{29}", 1)])
26 let u = Swift.Dictionary<String, Int>(uniqueKeysWithValues: [])
```

The index records the initializers at:

- `7:13 init(action:label:)`;
- `12:13 init(role:action:label:)`;
- `13:37`, `15:37 init(_:uniquingKeysWith:)`;
- `16:46`, `22:20 init(minimumCapacity:)`;
- `17:37`, `18:37 init(repeating:count:)`;
- `23:9`, `25:9`, `26:15 init(uniqueKeysWithValues:)`.

The audit's rows:

```
uncovered  ?               init(_:uniquingKeysWith:)       init  2   src/v.gikh:12  unresolved
uncovered  ?               init(minimumCapacity:)          init  2   src/v.gikh:15  unresolved
uncovered  ?               init(repeating:count:)          init  1   src/v.gikh:16  unresolved
uncovered  ?               init(uniqueKeysWithValues:)     init  3   src/v.gikh:22  unresolved
uncovered  SwiftUI.Button  init(role:action:label:)        init  1   src/v.gikh:11  no-group
```

These are kept correctly:

- a comment between `>` and `(`;
- `[Int]` inside a generic argument list;
- a label on the next line after `<String, [Int]>(`;
- `"\u{29}"`;
- `Swift.Dictionary<…>`;
- an implicit `.init(…)`.

Three are dropped although an English label is spelled:

- line 7, `Button` with its first trailing closure on the next line, followed by `label:` (**R1**);
- line 18, `[Int](repeating:count:)` (**R2**);
- line 15, a regex literal holding `"` before the label (**N1**).

### F2: audit over no Mode C exits 2. Holds

| `--compiled` | Result |
|---|---|
| `proj/build` | exit 2, `gikh: audit: no Mode C file … inside proj/build; …` |
| `proj/build/store` | the same |
| `proj/src` | exit 2, `gikh: no index store under proj/src …` (correct: no store there) |
| an empty directory | exit 2, no index store |

The guard runs before any extraction. The only gap I found is the wording (R5).

### F3: `--add` refuses a keyword's word. Holds for the cases asked; one disagreement with A→B (R4)

- `run()` = `פֿונקציע()` written with the precomposed `U+FB4E` is refused (normalization works).
- A label that is a keyword's word passes check 3a. `גיין(אויב:)` was refused, but only by check 6,
  because `גיין` is not a lexicon word.
- `check()` = `פֿאַראַן()` is accepted. `#פֿאַראַן` is `#available`, so this collides only if the
  name is a macro written after `#`. This is the `afterPound` rule of A→B, which `--add` does not
  apply (N2).
- `get()` = `קריגן()` is refused. A→B writes that name: R4.

### F4: syntactic scan through generic specializations. Holds; the sugar gap remains (R3)

I ran `gikh scan f4/src --format table` from the repository root:

```swift
let a = [Int](repeating: 0, count: 3)
let b = [String: Int](uniqueKeysWithValues: [])
let c = Swift.Array<Int>(repeating: 0, count: 3)
let d = Result<Int, Error>.success(1)
let e = Array<Array<Int>>(repeating: [], count: 1)
let g = Array<Int>.init
let h = Set<Int>.Element.self
let i = Optional<Int>.none
```

What I found:

- These come out right: `?.Result success(_:) func`, `?.Optional none var`, the nested
  `Array<Array<Int>>`, and the generic arguments as types.
- `Swift.Array<Int>(…)` gives `? Swift type` and `?.Swift Array(repeating:count:) func`. This is
  the known gap in D-0081 item 6 (N4 of the W08 review).
- `[Int](…)` and `[String: Int](…)` give nothing. There is no `init(uniqueKeysWithValues:)` row, and
  `String` is not counted at all. Only one `init(repeating:count:)` row exists, from line 6
  (**R3**).

### F5: argument labels are not property uses. Holds

`f5/src/p.swift` and `f5/src2/q.swift` hold every form of instance-property use I could think of
(dump: `gikh scan src --dump-index --built store`, filtered to kind 19). Roles: 65548 is
reference+read, 65556 adds write, and 65564 has both.

| Use | Roles |
|---|---|
| `$pt.x` and `$size.width` (Binding dynamic member) | 65548 |
| `KeyPathComparator(\.path)` and `map(\.lastPathComponent)` | 65548 |
| `#keyPath(NSView.frame)` | 65548 |
| `o.observe(\.v.frame)` | 65548 |
| `#Predicate<URL> { $0.path.isEmpty }` | 65548 (plus implicit 65804, already skipped) |
| `opt?.x`, `if case let .some(px) = opt?.y` | 65548 |
| `withUnsafeMutablePointer(to: &r.origin.y)` | 65564 |
| `r.size.width += 2`, `c.x.negate()` | 65564 |
| `\NSView.frame.origin` | 65548 |
| `@Environment(\.colorScheme)`, `@Environment(\.dismiss)` | 65548 |
| `.environment(\.locale, …)`, `.transformEnvironment(\.font)` | 65548 |
| `#selector(getter: NSView.frame)` and `#selector(setter: NSView.isHidden)` | 65548 |
| `super.frame` in an override's `didSet` | 65548 |
| `CGRect(origin: .zero, size: .zero)` labels | **65540**: dropped, correctly |
| `CGPoint(x: tup.x, y: …)` labels | **65540**: dropped, correctly |

A property's declaration or override (`override var frame`, `var body`) has role 2562: definition,
no `reference`. It goes through step 1c, so the rule does not touch requirements or overrides.

The rule also acts in the audit, which shares `IndexResolver.uses`. Probe `f5c`, Mode C:

```swift
let p = CGPoint(x: one, y: one)
let k = p.y
```

It gives `CoreFoundation.CGPoint init(x:y:)` on line 3 and `CGPoint y var` on line 4 only. The
English labels are still reported, through the initializer's row.

**Labels wrongly kept.** I found none:

- overlay initializers record no label (tests report §F5);
- a framework Swift struct's memberwise initializer is internal and cannot be called;
- the program's own structs are excluded as project USRs.

### F9: respelling paths removed. Holds, with one inaccuracy in D-0077

- `grep -rni respell Sources docs/tooling.md` finds only `LexiconCheck`'s task-0102
  `respellingMerges`, which is a different feature, and the new §5.2.3 text.
- D-0077 item 1 says a foreign `--lexicon` "is still refused by D-0054's own check". I replayed the
  tests author's case with the lexicon `{פאראן}`, where p2 already holds `a() = פֿאַראַן()`:
  - `--add 'App.S.b()' 'פאראן()' --project p2 --lexicon lex` now gives `added … exit 0`, so p2
    holds two entries that merge in Mode B;
  - `gikh to-yiddish` with that project and lexicon then fails with
    `the word פֿאַראַן is not in the lexicon` (exit 1).

  So nothing goes through silently. The refusal comes from check 6 at A→B time, not from the
  D-0054 merge check (**N3**, wording only).

### F10: tests for the review's wrong implementations

`W08R_6` and `W08R_7` pin items 1, 2 and 4–9, and `W08R_1` pins item 3 (tests report §F10). I read
the tests' coverage table. I did not mutate the code to confirm that each test fails.

## 3. Findings

### R1 (should-fix). The audit drops `Button` + a next-line `{ … }` + `label:`

- **Reproduction:** §2 F1, physical lines 7–11. Swift compiles this as a trailing closure, and the
  index records `7:13 init(action:label:)`. No `init(action:label:)` row appears; `label:` is
  English in Mode C.
- **Cause:** `CallLexer.callLabels` calls `skipTrivia(newlines: false)` before the first `{`
  (D-0081 item 5).
- **Why the fix is safe:**
  - Allowing line ends there matches how Swift parses.
  - It can only make the lexer collect more labels, so it can only keep more rows.
  - The locked drop cases (`HStack { }` followed by the statement `f(spacing:)`, a multi-line
    `VStack { }.padding()`) stay dropped, because neither has `label: {` after the closure.
- **Who writes this:** anyone who puts braces on their own line in Mode B (Allman style).

### R2 (should-fix). The audit drops initializers called through type sugar

- **Reproduction:** §2 F1, line 18. `[Int](repeating: 1, count: 2)` is recorded at `18:37`, which
  is the `[`. `CallLexer.identifier()` returns nil there, the labels are `[]`, and the row is
  dropped.
- **Same mechanism:** `[String: Int](uniqueKeysWithValues:)` and `Int?(…)`.
- **Fix:** before the argument list, skip a bracketed type (and a trailing `?` or `!`) when the call
  starts at `[`.

### R3 (should-fix, syntactic mode only). The scan does not see sugared callees

- **Reproduction:** §2 F4. `[Int](…)` and `[String: Int](…)` produce no row: no initializer row,
  and `String` inside the sugar is not counted either.
- This is F4's class, "which names would stay English", and D-0081 item 6 does not mention it.
- **Fix:** handle an `ArrayExprSyntax` or `DictionaryExprSyntax` callee with one element that is a
  type. Otherwise record the gap next to item 6.

### R4 (note/should-fix). `refuseKeywordWord` is not exactly A→B's rule

`AToBConverter` (`Sources/GikhCore/AToBConverter.swift:354`) skips the collision when
`keyword.english == bare`. A name that *is* the keyword in English keeps its Yiddish:

- `gikh to-yiddish` of `struct Store { func get() {} }` writes `פֿונקציע קריגן()`, with or without a
  dictionary-3 entry `get() = קריגן()`;
- yet `gikh lexicon --add 'App.Store.get()' 'קריגן()'` gives:

  ```
  gikh: lexicon --add: get() = קריגן(): Mode B reads קריגן as the keyword `get` (its word קריגן), so A→B never writes it as a name (D-0072)
  exit=1
  ```

  The entry is redundant, so the refusal costs little. But its message is false, and so is
  D-0081 item 2's "the two cannot disagree".
- **Fix:** return when `keyword.english == addition.english.baseName`. `W08R_3` uses `fetch()`, so
  no locked test changes.

### R5 (should-fix, wording). `--compiled <build dir>` contradicts the new message

- The usage line (`Sources/gikh/main.swift:28`), the missing-option error
  (`ToolingCommands.swift:588`) and `docs/tooling.md:540` all say `--compiled <build dir>`.
- The new F2 message says `--compiled must name the directory that holds the Mode C sources, not
  the build directory`.
- A user who follows the usage line gets exit 2. The usage text should say what to pass, for
  example `<dir holding the Mode C sources and their index store>`.

### R6 (should-fix, docs). `docs/tooling.md` claims more than the code does

- **§4.2 and §9 item 7.** "A call keeps its row when it spells one anywhere" is not complete. §9
  item 7 lists only the 20 000-scalar limit under "Not handled". It should also list:
  - a first trailing closure on a later line (R1);
  - a sugared type callee (R2);
  - regex literals (N1).
- **§5.2.2 check 3a.** "A→B never writes such a name" is false when the English name is the keyword
  itself (R4).
- **§3.3 step 1b.** "A real use, key paths included, always has `read` or `write`" agrees with
  every case I measured (§2 F5).
- **The other edits** (§3.4, §4.5, §5.2.3, §9 items 10 and 15) match the code.

### N1 (note). Regex literals in the argument list

`Dictionary([(String(describing: #/"/#), 1)], uniquingKeysWith: …)`, line 15, is dropped. The `"`
inside the regex starts a "string" that runs to the end of the line. The implementer named this
doubt. It is rare in Mode C, but the docs should list it (R6).

### N2 (note). The `#`-keyword rule is not in `--add`

- A→B also refuses a name that, written after `#`, reads as a `#` keyword (`afterPound`, D-0049).
- `--add 'App.Store.check()' 'פֿאַראַן()'` is accepted, and `#פֿאַראַן` is `#available`.
- This matters only for project macro names. The implementation report says "a name cannot start
  with `#`", which misses this case.

### N3 (note). D-0077 item 1 names the wrong guard

See §2 F9. A foreign `--lexicon` is caught at A→B by check 6 ("not in the lexicon"), not by
D-0054's merge check.

### N4 (note). The W08 check scripts are absent at this commit

`scripts/checks/W08.2.sh` and `W08.3.sh` are not in 6eaa06ac, so I could not run them. The W08
review's suggested F1 and F2 steps for W08.3 (tests report §5) remain to be done by checks-w08b.

## 4. The six choices of D-0081

| # | Verdict |
|---|---|
| 1 | **Right.** Every real kind-19 use I measured has `read` or `write`, and only memberwise labels are bare (§2 F5). Enum cases (kind 15) would be lost by a wider rule. Keep it. The doubt about a future toolchain stands; `W08R_5` and the W08.1 goldens are the guards. |
| 2 | **Right in intent, not exact.** I would change it to apply A→B's `keyword.english != bare` exception (R4), and say the `#` rule is out of scope or apply it (N2). "Cannot disagree" is not true today. |
| 3 | Acceptable. A separate function keeps the locked `add` tests' inputs. The cost: a future caller of `ProjectDictionaryEditor.add` must remember to call it too. |
| 4 | **Right.** Exit 2 for every cause is the safe reading. The wording must be reconciled with the usage line (R5). |
| 5 | **I would change it.** Swift accepts the first trailing closure on a later line, and the restriction is in the unsafe direction: it drops rows that spell English (R1). Allowing line ends before the first `{` can only keep more rows, and the locked drop cases stay dropped. |
| 6 | Acceptable as a known gap, but incomplete. Type sugar (`[T](…)`, `[K: V](…)`) is the same class, in both the scan (R3) and the audit (R2), and should be recorded or fixed. |

## 5. Files and cleanup

- **Written in the repository:** `evidence/W08/0116-review.md` (this file).
- **Scratch** (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-0116/`, sources and logs only):
  - probes `f1/`, `f3/`, `f4/`, `f5/`, `f5c/`, `f9/`;
  - dumps `f5/dump.tsv`, `f5/dump2.tsv`;
  - `build.log`, `test-full.log`.
- **Deleted:**
  - the workspace `.build` and `.swiftpm`;
  - every probe's index store and symbol-graph cache.
- **The workspace:** `jj workspace forget review-0116` was run, and `.worktrees/review-0116` was
  removed.
- **`du -sh` of scratch afterwards:** 560K.
- **`df` at the end:** 20 GiB free.
- I recorded no spurious failure.

VERDICT: ACCEPT WITH FOLLOW-UPS
