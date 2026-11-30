# W08 independent review (reviewer-w08)

Reviewer: reviewer-w08 (claude-opus-5-5). I did not write any of W08. I reviewed the implementation
commit c8a8e7b8 and the decisions commit 7c5cb44 (D-0068, D-0069). I trusted no report.

Every experiment ran on my own copy, made with `git archive HEAD` at 7c5cb44, in
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-w08/copy`, and on small packages I wrote
under `…/reviewer-w08/`. I wrote only this file in the repository. I ran no jj or git command
that writes.

## 0. Summary

- Nothing was bent. The build, all 665 tests, W08.2 and W08.3 pass on my copy. `canonical.yaml` is
  unchanged, and the code cannot write it (§2).
- Index-mode `gikh scan` is accurate in my probes. Against a syntactic scan of the five apps, every
  index miss falls into an expected category (§3.3).
- The weak spots:
  - `gikh audit` can report clean when English is present:
    - F1: its initializer filter hides English labels;
    - F2: it passes vacuously when it finds no Mode C file.
  - `lexicon --add` accepts keyword words (F3), which A→B then refuses to use.
  - The syntactic scan misses generic-specialized calls (F4).
  - One of D-0069's four "real" additions is not a member use (F5).
- None of these is caught by a locked test. All can be fixed without changing a locked file.

## 1. Commands run and results

```
$ df -h /System/Volumes/Data         # 17 GiB free at start, 15–17 GiB during
$ cd …/reviewer-w08/copy
$ python3 -I scripts/testlock.py verify --tree-only
lock: 658 locked file(s) verified
$ (main checkout) python3 -I scripts/testlock.py verify
lock: 658 locked file(s) verified
$ shasum -a 256 lexicon/canonical.yaml
8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e  lexicon/canonical.yaml
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (122.13 sec)
$ NO_COLOR=1 swift test -Xswiftc -warnings-as-errors
✔ Test run with 665 tests in 86 suites passed after 12.594 seconds.
```

The W08.2 and W08.3 scripts came from `.worktrees/w08-checks/scripts/checks` as they stood at
06:24Z. Their SHA-256:

- `W08.2.sh`: `96d0b6cf…f334fa`
- `W08.3.sh`: `4c86e37b…2d151`

I ran each with `NO_COLOR=1 GIKH_ROOT=<copy> bash <script>`:

```
W08.2 exit=0  W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
W08.3 exit=0 (111 s)  gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2
```

I did not run W08.1, which needs xcodebuild of the five apps, and whose script is still being
corrected. I did not run W08.4 either (§9).

## 2. Was anything bent?

**Locked files.**

- `git diff --stat eaceb7e HEAD -- Tests/GikhCoreTests Tests/Fixtures/W08` shows only the new
  `W04_10_BaseNames.swift` (task 0016). Not one W08 test or fixture byte changed after the lock
  commits eaceb7e/f8e335a/22360d1.
- 12 files and 95 `@Test` functions: 13+6+4+11+9+4+12+6+7+8+8+7 by file.
- The implementation commit touches nothing under `Tests/`, `scripts/`, `Spikes/`, `bibliotek/`, or
  any `lexicon/` tier file. It adds only `lexicon/common-words.yaml` (`format: 1`, `words: []`).

**Hard-coded answers.**

- I grepped the 13 source files for fixture names and paths, and for fixture words. The search
  terms were `NoteTool`, `ReiseApp`, `TripStore`, `Fixtures`, `W08`, `expected`, `אַדרעס`, `shout`
  and `uppercased`.
- Only doc comments and generic error texts matched. No branch is keyed to a fixture.
- The one test-driven text is the unpointed `ביבליאטעק (dictionary 2)` (D-0068 item 10). It is
  harmless.

**Can any command write `canonical.yaml`? No. Proof by enumeration of every write in the W08 code**
(`grep -nE 'write\(|atomically|createFile|moveItem|copyItem|removeItem|replaceItem'` over the
13 files). The writes are:

| Line in `Sources/gikh/ToolingCommands.swift` | What it writes |
|---|---|
| 688 | `<--project>/לעקסיקאן.yaml` (`--add`) |
| 780 | `<--lexicon>/suggested.yaml` |
| 781 | `<--lexicon>/candidates.yaml` |
| 305 | `<cache>/interfaces/<M>.swiftmodule/arm64-apple-macos.swiftinterface` |
| 161–162 | a UUID-named temporary file |
| 220, 233–236 | `<cache>/<sdkVersion>/<module>` (deleted and recreated), plus its `.complete` marker |

None of these paths can end in `canonical.yaml`:

- the file names are fixed literals;
- the interface path always ends `.swiftmodule/arm64-apple-macos.swiftinterface`.

Every tier write is `Data.write(options: .atomic)`, which renames a new file over the path. A
symbolic link or hard link at `suggested.yaml` or `לעקסיקאן.yaml` is replaced; its target is not
written through. `SuggestionPlan` has no canonical member.

I also tested this directly:

- `--add` (10 attempts) and `--suggest` (§4) on copies, with a SHA-256 of every tier file before and
  after. Canonical never changed.
- Every rejected `--add` left every file byte-identical (the "(unchanged)" lines in §4.1).

## 3. Does it do what the documents say? (own inputs)

### 3.1 Index mode on my own package

The package is `reviewer-w08/pk`, built with `swift build` (the store is at `.build/out`). It has:

- two targets, `Lib` and `Tool`;
- `Lib` declares `Helper`, `Date` and `extension String { var shout }`;
- `Tool` declares its own `Helper`;
- uses of `Foundation.Date()` and `Lib.Date(tag:)`;
- protocol requirements (`description`, `allCases`, `rawValue`, `init(rawValue:)`), an
  `NSObject` override, `==`, `reduce(0, +)`, a nested type, `#Predicate`, `sin`, `NSRange(_:in:)`,
  `names[0...].filter`, `NSMutableAttributedString(string:)` / `append`, and
  `Dictionary<String, Int>(uniqueKeysWithValues:)`.

Command: `gikh scan ../pk --built ../pk/.build --cache ../cache` (first run 3 min 15 s, extraction
included). Result: 45 symbols. Every row is correct as a declaration:

- the project's own `Lib.Date`, `Lib.Helper` and `String.shout` do not appear, while
  `Foundation Date` does;
- `CustomStringConvertible description`, `CaseIterable allCases` and `RawRepresentable rawValue` /
  `init(rawValue:)` carry `implements: requirement`;
- `Swift.String uppercased()` (also through `shout`) is right;
- `Foundation.NSAttributedString init(string:)` counts 2 uses (the inherited initializer of
  `NSMutableAttributedString` too);
- `#macro Predicate(_:)` is covered through dictionary 5;
- `sin(_:)` is unresolved (D-0069);
- operators are dropped as TL §3.3 step 4 says.

`NSObject`'s `override var description` is reported as `ObjectiveC.NSObjectProtocol description;
implements: requirement`. That is the declaration the index's `overrideOf` names, so it is correct.

### 3.2 Syntactic mode on the same package (`gikh scan ../pk`)

Where the two modes should agree, they agree: the same type names, the same member names, and
call-site labels where these equal the declaration's. The known limits of TL §3.4 account for the
expected differences:

- `sin(_:)` is covered syntactically but unresolved by index;
- `append(_:)` is "covered" by any wrapper with that signature;
- requirement implementations are absent.

Two departures are defects or near-defects:

- F4: `Dictionary<String, Int>(…)` is missing entirely.
- Note N4: module qualifiers are taken for types:
  - `Foundation.Date()` gives `? Foundation type` and `?.Foundation Date() func`;
  - the project's own module `Lib` gives `? Lib type; words: lib` and `?.Lib Helper(name:)`.

### 3.3 Independent cross-check on the five apps

I ran the syntactic scan of each `.mode-a/<app>` and compared it with the implementer's index tables
(`tmp/w08-impl/out/<app>.table`). These are data from the implementation under test, but they are
compared against a different resolver. Every syntactic row with no index counterpart was one of:

- an initializer written at the call site with fewer labels than its declaration (defaults,
  trailing closures), for example `?.CommandConfiguration init(commandName:abstract:)` → index
  `init(commandName:abstract:usage:…)`, or `String(localized:)` →
  `Swift.String init(localized:table:bundle:locale:comment:)`, correctly in `Swift.String`
  through the enclosing extension (D-0068 item 2);
- the viewer's `Harness/main.swift`, which no target indexes (`CommandLine`, `zip`, `exit`,
  `allObjects`, `enumerator(at:…)`), as D-0069 says;
- generic parameters (`Element`).

I found no index miss of a symbol a target compiles.

### 3.4 `gikh audit` on Mode C I wrote

The package is `reviewer-w08/pk2`. It has one file whose first line is
`#sourceLocation(file: "src/v.gikh", line: 1)` and which is otherwise English SwiftUI and Swift.
Command: `gikh audit --compiled ../pk2 --project ../pk2 --cache ../cache`.

- Exit 1. 17 rows.
- `src/v.gikh:N` lines are offset correctly.
- Statuses follow TL §4.3:
  - `print` is variadic: fallback, task 0095;
  - `View body` is a requirement: fallback, task 0092;
  - `Button`, `Text`, `VStack` and `Label` are wrapped;
  - `Text(verbatim:)` and `Array(repeating:count:)` are uncovered.
- It also exposed F1 and F2.

### 3.5 `lexicon --scan` on Mode B I made

I made the Mode B with `to-yiddish` from a Mode A file holding:

- a hex literal `0xFF` and `1e5`;
- string interpolation `"\(qux) \(self.qux)"`;
- a key path `\Zork.qux`;
- `#if DEBUG`;
- a backticked label.

Result: 16 names in 1 of 1 files, exit 1. Interpolated code is scanned. Number literals with
letters are not reported. `DEBUG` after `#אויב` and `` `zap` `` are reported. Columns are counted in
scalars, bidi marks included. All correct.

## 4. Findings

Grades: **must-fix** (blocks acceptance), **should-fix** (a follow-up task before the tool is
relied on), **note**.

### F1 (should-fix; before W09 uses `gikh audit` as evidence). D-0068 item 7 hides English labels

Reproduction: `reviewer-w08/pk2/Sources/App/v.swift`, audited as in §3.4. The index has
`init(action:label:)` at line 7 and `init(uniqueKeysWithValues:)` at lines 15 and 16
(`gikh scan ../pk2 --dump-index --built ../pk2/.build`). The audit lists the first only through
line 8's `Button(action:)`, and the second not at all.

`AuditSpelling.spelledLabels` (`Sources/GikhCore/Audit.swift:174`) drops an initializer whose
English labels it cannot see between the name and the matching `)`. Two common shapes defeat it:

1. **A trailing-closure label.**
   - `Button { print("x") } label: { Text("a") }` resolves to `SwiftUI.Button init(action:label:)`.
   - The scanner stops at the space after the name, finds no `(`, and returns `[]`, so the
     occurrence is dropped.
   - Yet `label:` is an English label spelled in Mode C.
   - With the type name wrapped (Yiddish `״…` typealias, excluded) and this initializer not
     selected, nothing English remains in the report.
2. **A generic argument list with a comma.**
   - `Dictionary<String, Int>(uniqueKeysWithValues: …)` (lines 15 and 16).
   - The name skip stops at the space inside `<String, Int>`, so the call is dropped and
     `uniqueKeysWithValues` disappears.
   - `Array<Int>(repeating:count:)` and `Set<Int>(minimumCapacity:)` (no comma) are listed.

Smaller holes, by reading the code:

- a `)` inside a comment in the argument list ends the scan early;
- raw strings `#"…"#` are not modelled.

Fix:

- skip a balanced `<…>` after the name;
- after the closing `)` (or with no `(`), also collect `label:` before each additional trailing
  closure;
- better, decide from the occurrence itself: an initializer occurrence whose labels are all
  defaulted or trailing is dropped only if no non-`_` label token of the call is English.

No locked test pins `droppingUnspelledInitializers` (§6), so the fix is free.

### F2 (should-fix). `gikh audit` passes vacuously when it finds no Mode C file

Reproduction:

```
$ gikh audit --compiled ../pk2/.build --project ../pk2 --cache ../cache
gikh audit: pk2: 0 symbols used in English in Mode C: 0 fallback, 0 wrapped, 0 uncovered
exit=0
```

`--compiled ../pk2/.build/out` (the store root itself) gives the same. The Mode C file lies outside
`--compiled`, so its path stays absolute. `ToolingCommands.swift:601` skips absolute paths, finds no
Mode C file, and reports clean.

The same happens with an Xcode build when someone passes `Index.noindex/DataStore`, which TL §3.2.2
accepts as a store root. A clean audit then means "looked at nothing". This is exactly the
vacuous-pass failure the handover warns about (item 7).

Fix in the CLI (no locked test is involved; the API test `withNoModeCFilesTheReportIsTheFirstLineOnly`
concerns `AuditReport`): when the store has project occurrences but no Mode C file is found, exit 2
with `gikh: no Mode C file (first line #sourceLocation) among the files the index records under
<dir>`. Printing the number of Mode C files read on standard error would also help.

### F3 (should-fix; a gap in TL §5.2.2). `--add` accepts names whose Yiddish word is a keyword's word

Reproduction (scratch project `reviewer-w08/addp`, real lexicon):

```
$ gikh lexicon --add 'App.Store.run()' 'פֿונקציע()' --project ../addp   # func's word → exit 0, written
$ gikh lexicon --add 'App.Store.go()' 'לאָז()' --project ../addp        # let's word  → exit 0
$ gikh lexicon --add 'App.Store' 'אויב' --project ../addp               # if's word as a TYPE name → exit 0
$ gikh lexicon --add 'App.Store.make(x:)' 'אויב(אַנדערש:)' --project ../addp   # exit 0
```

The rest of the toolchain refuses such a name:

- **A→B.** I used a project dictionary mapping `App.Store` to `באַשטימען` (var's word) and ran
  `gikh to-yiddish a.swift --project p --module App`. It printed:

  ```
  warning: "Store" would be written "באַשטימען", the word of the keyword "var"; the name stays English
  ```

  and kept `Store` in Mode B.
- **The generator.** D-0056 item 10 never gives a wrapper a keyword's word (`keyword-word`).

So `--add` writes an entry, exit 0 and "added …", that can never take effect. Mode B keeps the
English name, which breaks the "100% Yiddish" rule without the user being told why.

TL §5.2.2 has no keyword rule. The implementation follows the text, so this is a design gap, not a
bent implementation. Fix: a check 6b, "a Yiddish word of the signature is a keyword's word or a
variant of one (D-0045) →
`<yiddish> uses the word <w> of the keyword <english>: Mode B would read it as the keyword`". This
needs a decision, since the text does not have it.

Related **note**: `--suggest` likewise appends `widget = פֿונקציע` to `suggested.yaml` when
dictionary 4 proposes a keyword's word, and `lexicon --check` reports "no conflicts" (§4.2 run).
Dictionary 4 is agent-written, so the user's review is the only guard.

### F4 (should-fix; syntactic mode only). Calls through a generic specialization are not seen

Reproduction: `gikh scan ../pk` (no `--built`). `Dictionary<String, Int>(uniqueKeysWithValues: …)`
yields neither `? Dictionary type` nor `?.Dictionary init(uniqueKeysWithValues:)`. Only the
generic arguments `String` and `Int` are counted. The index mode lists both.

Cause: `SyntacticScanner.visit(FunctionCallExprSyntax)` (`Sources/GikhCore/SyntacticScanner.swift:191`)
handles a `DeclReferenceExprSyntax` or `MemberAccessExprSyntax` callee. A
`GenericSpecializationExprSyntax` falls to `walk(callee)`, and a bare `DeclReferenceExpr` records
nothing.

TL §3.4's first table row ("a call whose callee is a capitalized name `T(…)`") covers `T<…>(…)` in
intent. The syntactic scan's question is "which names would stay English", and here it answers "none".

### F5 (should-fix, in D-0069 item 4). `Foundation.CGPoint y` is not a member use

D-0069 item 4 and implementation report §7(b) say "`Styling.swift` uses `.y` … It belongs in the
selection". It does not. `grep -rnE '\.(x|y)\b' .mode-a/swiftui/Sources` finds nothing.

The 3 uses the scan counts are the **argument labels** of the Clang memberwise initializer
`CGPoint(x:y:)`. The index records them as references to the C fields:

```
RecipeBook  Sources/Styling.swift  101  47  65540  19  0  y  c:@S@CGPoint@FI@y  …
```

(`tmp/w08-impl/out/swiftui.dump`; column 47 is the `y:` of `CGPoint(x: bounds.midX, y: …)`.)
`Foundation.CGPoint x` is "covered" for the same reason.

Consequences:

- The scan emits a spurious `var` row (and a selection item) for every field label of every C
  struct initializer the apps call: `CGSize(width:height:)`, `CGRect(x:y:width:height:)`,
  `NSRange(location:length:)`, and so on.
- D-0069 item 4's justification for one of its four additions is wrong. It is harmless to the
  library (one extra wrapper), but the decision record should say so. Alternatively, the scan
  should skip a C-field reference (`c:@S@<T>@FI@<f>`) that sits at an argument label of an
  initializer call of `<T>` on the same line.

I spot-checked the other three additions, and they hold:

- `NSRange(token.range, in: text)` is at `viewer/Sources/SourceTextView.swift:78`;
- `dismiss()` is called in swiftui and swiftdata;
- `App init()` is a requirement initializer.

I also spot-checked D-0069's 20 drops against `.mode-a` sources (grep, `.build` excluded). Each
holds:

| Item | What the sources show |
|---|---|
| `FileHandle` | no app source (only the ArgumentParser checkout under `.mode-a/cli/.build`) |
| `URLResponse` | inferred; `HTTPURLResponse` is spelled and is in the scan, `covered` |
| `CommandLine` | only `viewer/Harness/main.swift:8` |
| `DirectoryEnumerator` | only `Harness/main.swift:56` |
| `CodingKey`, `IndexSet`, `UTF8View`, `KeyEquivalent`, `ButtonStyle`, `BounceSymbolEffect`, `ObservationRegistrar` | never spelled |
| `Anchor` | only inside the identifier `garnishAnchor` |
| `Material` | `.regularMaterial` appears as `SwiftUI.ShapeStyle regularMaterial` |
| `WriteConfiguration` | spelled as the protocol's typealias |
| `Namespace.ID` | inferred from `@Namespace var` |
| `sin` | called in `charts/Sources/WeatherStore.swift:30–34` and unresolved, as stated |

### F6 (note). D-0068 item 3 (host-type fallback): sound, one behaviour to know

The fallback applies only to USRs absent from every graph. It names the **static receiver type**,
not the declaring type:

- `names[0...].filter { … }` → `Swift.ArraySlice filter(_:)`, not-selected;
- `["a"].filter` → `Swift.Array filter(_:)`, wrapped.

This matches how the generator names such members: `Swift::Array.פֿילטרירן` wraps the
`_ArrayProtocol` member under `Array` (`Sources/ביבליאָטעק/״גיך/״גיך.swift:130`). So a selection
item it proposes is one the generator can produce.

It cannot make a symbol falsely *covered*: "covered" needs a manifest entry with that namespace and
signature, that is, a wrapper that exists on that type. A missing-from-graph member inherited by a
subclass would be attributed to the subclass, giving a duplicate wrapper rather than a lie. I could
not construct a wrong-type case that changes a status. For initializers, `typesAt` takes every type
reference at the init's own position. Without a type there (`.init(…)`), the result is unresolved,
not a guess.

### F7 (note). D-0068 item 4 (dedupe): sound

The key is (file, line, column, roles, USR, name), with the module ignored. Distinct uses cannot
share all six. Relations are not in the key, so two units that differ only in relations collapse,
which is harmless.

### F8 (note). D-0068 items 1, 2, 5, 6, 8–13

- **2** is right: `Swift.String.Encoding utf8` and `Swift.String init(localized:…)`.
- **6** departs from TL §3.7's exit 2 by design. When the committed ArgumentParser interface is not
  found (cwd not the repository root), ArgumentParser symbols come out `unresolved` with exit 0
  and one note on standard error.
- **12**: `to-hybrid <file>` goes through W06's `-o` path rather than TL §6's
  "nearest `gikh-fallbacks.yaml`" description. Not checked further.
- The others are message texts, or the smallest reading. Sound.

### F9 (note). D-0064 item 4 (the respelling note and the D-0054 refusal) is unreachable and unpinned

Check 6 requires every word of the signature to be the `yiddish` of a canonical or suggested entry,
and variants do not count (LF §9). I decoded the compiled spelling table (939 rows) and the 962
canonical and suggested words: **no variant is a lexicon word**. Example:

```
$ gikh lexicon --add 'App.S.a()' 'שאפן()'
gikh: lexicon --add: שאפן() uses words in neither canonical nor suggested: שאפן
```

So `respelled(x) == x` for every accepted name, and `respellingNote` never fires. No locked test or
check exercises it (`grep -i respell` over the W08 tests and scripts finds nothing).

Also, `LexiconEditing.respelled` calls `spellWord` without the keyword exception that keyword-aware
`fmt` applies (D-0045, D-0051). If the path ever became reachable, its note could name a spelling
`fmt` does not write.

Either drop the path or give it a test with a lexicon where it can fire.

### F10 (note). What the 95 locked tests leave unpinned: wrong implementations that pass

The scan fixture is one CLI package with one unit. The audit fixture has three rows. No test
references `droppingUnspelledInitializers`, `receivedBy`, `homeModule`, unresolved, `no-group`,
`override` or on-demand extraction (`grep` over `Tests/GikhCoreTests/W08_*`). Each of these would
pass all 95 tests:

1. No host-type fallback (every underscored-protocol or Clang-overlay member unresolved).
2. No dedupe (uses doubled when a file is in two targets).
3. `droppingUnspelledInitializers` returning its input, or dropping every init. W08.3's build
   fixture has no labelled init with defaults, I believe; I did not test this one.
4. `homeModule` ignoring enclosing extensions (`String.Encoding` filed under Foundation).
5. Never marking `override`, and always `requirement`.
6. Any classification of unresolved or `no-group` symbols in index mode. The fixture asserts
   `nothingIsUnresolvedInTheFixture`.
7. On-demand extraction (TL §3.3 3c) never run; `s:So` Clang types never mapped.
8. The `--add` respelling path deleted, or made wrong (F9).
9. A `--scan` that skips the code inside string interpolation. No W08 `.gikh` fixture holds an
   interpolation (grep for `/(` in `Tests/Fixtures/W08/lexicon/scan/src` finds 0). The real tool
   does scan it (§3.5).

Items 1–6 are pinned only by the W08.1 app goldens, which are not locked yet, and by their anchors
(16 lines).

### F11 (note). The check scripts (not final)

- **W08.1.** The app goldens were produced by the implementation under test
  (`tmp/w08-impl/goldens`, implementation report §3). "Matching golden output" therefore pins
  regressions, not correctness. Only `apps/{cli,swiftui}/anchors.txt` (8 lines each, locked) are
  independent.
  - Someone other than the implementer should review the goldens before they are locked. §3.3 is
    one way: a syntactic-versus-index comparison.
  - F5 shows a golden row that is wrong in meaning.
- **W08.2.**
  - Sound: exact messages, byte-identical on rejection, canonical SHA-256 and inode/mtime, and a
    whole-tree snapshot.
  - Step 5 (`--suggest` on a copy of the real lexicon) is vacuous while `common-words.yaml` is
    empty: it proves only "no crash, no write".
  - No step covers F3.
- **W08.3.** Sound for what it tests. It cannot see F1 or F2: the fixture's Mode C is inside the
  build directory, and its initializer has a spelled label.

### F12 (note). Small robustness points

- `--suggest` writes `suggested.yaml` and then `candidates.yaml`. If the second write fails, the
  first is not rolled back (`ToolingCommands.swift:780–781`).
- **A CRLF `לעקסיקאן.yaml`** is refused with "names is not its last top-level key". The message is
  misleading: the real cause is the `\r`.
- **The symbol-graph cache key** is `<sdkVersion>/<module>`. It does not include the `-I` inputs.
  A cached ArgumentParser graph from the committed interface survives a build that provides a
  different ArgumentParser.
- **`-module-name`** of an `--interface` file is used unsanitized as a path component under
  `<cache>/interfaces/`. A `../` in it writes `arm64-apple-macos.swiftinterface` outside the cache.
  This is limited to that file name, so canonical cannot be reached.
- **`gikh audit` never sees English project names.** It excludes every USR declared in Mode C, so a
  project declaration left in English (`func go()`) never appears. This is by TL §4.1's definition,
  and `lexicon --scan` on Mode B catches it. W09 should use both.

## 5. The 13 choices of D-0068

| # | Verdict |
|---|---|
| 1 | Sound. Measured: the store is at depth 5 or 6. |
| 2 | Sound. Verified. |
| 3 | Sound (F6). |
| 4 | Sound (F7). |
| 5 | Sound. |
| 6 | Acceptable (F8). |
| 7 | **A convenient reading with holes: F1.** |
| 8 | Sound. |
| 9 | Sound. |
| 10 | Sound. |
| 11 | Sound. |
| 12 | Plausible, not verified beyond reading. |
| 13 | Sound. |

## 6. What I did not check

- W08.1: I did not run its script. I did not build the five apps or compare its goldens byte for
  byte.
- W08.4: 19 minutes, and I had no specific doubt about it.
- Audit on the apps' real Mode C, which does not compile yet (implementation report §6).
- `to-hybrid <file>` beyond reading.
- `--dump-index` format beyond its use as a probe.
- Multi-project merge (`ScanReport.merge`) with conflicting contexts.
- Unresolved, `no-group` and on-demand extraction rows in index mode, apart from `sin`.
- Concurrency of the cache when two scans extract at once.

## 7. Files

- Written in the repository: `evidence/W08/review.md` (this file).
- Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-w08/`:
  - the probes `pk/`, `pk2/`, `addp*/`, `kw/`, `ls/` and `sg/`;
  - the outputs `pk-index.table`, `pk-syn.table`, `syn-<app>.table`, `w082.log` and `w083.log`.
- Build output (`copy/.build`, `pk*/.build`, the symbol-graph cache) deleted at the end.

VERDICT: ACCEPT WITH FOLLOW-UPS
