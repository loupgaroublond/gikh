# W08 check scripts: fixes after the first real run (checks-w08b)

I am the second author of `scripts/checks/W08.1.sh`–`W08.4.sh` and `scripts/w08-goldens.sh` (first author: checks-w08, retired).
The scripts are still unlocked (D-0032 procedure). Their hashes before the implementation are in
`.worktrees/w08-impl/evidence/W08/check-scripts-before-implementation.sha256`. The new hashes, of the scripts and
the 55 golden files, are in `evidence/W08/checks-before-lock.sha256`.

## 1. The three defects the implementer found, and my fixes

### (1) The scan.diff golden embedded the `--selection` path as given
`gikh scan --format diff` prints `--- <selection path as given>` (`diffText(selectionLabel: selectionPath)`). Both
scripts passed the absolute `$G/selection.yaml`, so a golden made in one checkout could never match a run in another.

- **Implementer's fix:** run the scan with working directory `$G` and `--selection selection.yaml`.
- **My fix (different):** keep the working directory at `$ROOT`, as the plan and every other scan in the
  script do, and give the selection relative to it: `--selection Tests/Fixtures/W08/apps/<a>/selection.yaml`.
  `w08-goldens.sh` computes the same relative path (`os.path.relpath` from `$ROOT`). If `--out` is not
  `$ROOT/Tests/Fixtures/W08/apps`, it prints a note that the headers will not match W08.1.
- **Why:** the scan resolves the committed `file:` interface in `config.yaml` (ArgumentParser) relative to its working
  directory (impl-w08 handoff, trap 6). With `cd $G`, an app that needs that interface but has no build product
  for it would silently be scanned without it. Keeping the working directory at `$ROOT` avoids that change in
  behaviour.
- **Does it weaken what the golden pins?** No. The header still pins the path exactly as given, and it is now a
  stable, meaningful path. Every body line is still compared byte for byte. Step 7 (yaml-as-selection) still
  checks the absolute-path echo dynamically (`--- $WORK/sel-<a>.yaml`).

### (2) Mode A source only at `$ROOT/.mode-a`
- **Fix (I agree with the implementer):** `MODE_A="${GIKH_MODE_A_DIR:-$ROOT/.mode-a}"` in both scripts, as
  W07.8 does.

### (3) The to-hybrid smoke check needs a committed Mode B app (none before W09)
- **Implementer's fix:** fall back to `Tests/Fixtures/W08/audit-build/Sources/קליענט/main.gikh` and check only exit 0 plus
  non-empty output.
- **My fix:** the same fallback, used only when no committed example app is found (once W09 commits an app,
  that app's file is used). The output names which file was used and why. I made the check stronger so that it
  still means something with a three-line fixture. Following TL §6, the output must:
  - have exactly as many lines as the `.gikh` file (line L = `.gikh` line L);
  - not start with a `#sourceLocation` line;
  - differ from the input (B→C did something).

  On the fixture, the output is the three lines with bidi marks removed and English keywords (`import`, `let`).
- **Is it still meaningful?** Yes. It is the real `gikh to-hybrid <file>` path (BToC, compiled dictionaries,
  stdout form), on a committed Mode B file that is locked, with the line correspondence checked. It does not
  check app-scale input; W09's own checks cover that.

## 2. Other changes

- `export NO_COLOR=1` near the top of all five scripts (task 0111).
- All five scripts honour `GIKH_ROOT`. W08.1 and the goldens script also honour `GIKH_MODE_A_DIR`; W08.2–W08.4 do not use
  Mode A.
- `w08-goldens.sh`: `W08_APPS` (default: all five) makes the goldens for a subset, so a run fits under a time limit.
  It has no effect on W08.1.
- W08.4 redesign: see §4.
- W08.4's tar fallback also excludes `.jj`.
- W08.3: only the `NO_COLOR` line changed. W08.2: the `NO_COLOR` line, and later step 5b (§10).

## 3. Goldens

`Tests/Fixtures/W08/apps/<a>/` for cli, swiftui, charts, swiftdata and viewer, 11 new files each (55 in all):
`config.yaml manifest.yaml macros-and-selectors.yaml selection.yaml lexicon/{canonical,suggested,candidates}.yaml
sources.sha256 scan.table.txt scan.yaml scan.diff`. The `anchors.txt` files are not included: they are already
committed and locked (`Tests/tests.lock` lines 382–383), and the goldens script never touches them.

- **How they were made:**
  - Scratch tree `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w08b/tree`: an rsync copy of `.worktrees/w08-impl`
    at change `prtynwku` / commit `217deaf7` plus uncommitted edits, taken 2026-11-30 05:47 UTC, without
    `.build`/`.jj`. The `gikh` binary in w08-impl was newer than every file under `Sources/ bibliotek/ lexicon/`.
  - My scripts were copied into the scratch tree, which was built there (`.build` APFS-cloned from w08-impl first;
    SwiftPM rebuilt, 90 s). I ran no build in w08-impl.
  - Command:
    `GIKH_ROOT=$S/tree GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a bash scripts/w08-goldens.sh`
    (all five apps in one run, 22:02:23–22:11:19 local), then rsync into this workspace without `anchors.txt`.
- **Comparison with the implementer's scratch goldens** (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/goldens/apps`),
  `diff -r`: byte-identical except line 1 of each of the five `scan.diff` files. Mine have
  `--- Tests/Fixtures/W08/apps/<a>/selection.yaml`; theirs have `--- selection.yaml`. That is exactly fix (1).
  Changing the working directory to `$ROOT` changed no other output.
- **Before locking:** a reviewer still compares each `scan.table.txt` with `evidence/W08/experiments/<a>-scan.table.txt`
  and `evidence/W09/<a>/SYMBOLS.md` (plan §2.2). I did not do that review.

## 4. W08.4: 19 minutes, and what I changed

**Where the time goes:**
- Each `gikh bridge --generate --check` regenerates the whole library in memory with the debug `gikh`.
- Measured: about 144 s of CPU per run. `swift-synthesize-interface` is only a few seconds of that (Foundation
  2.8 s CPU, CoreGraphics 0.4 s).
- The original script ran three generations in sequence: in place; in a copy under he_IL/Kiritimati; and the
  negative control, one byte appended to `manifest.yaml` in the copy. That is 19 min at the time (machine load
  average 200–300).

**Change: two generations instead of three, run at the same time.**
- **Run 1, in place, unchanged:** must exit 0. This is the acceptance criterion itself and cannot be merged with
  anything.
- **Run 2, in the copy at another absolute path, `LC_ALL/LANG=he_IL.UTF-8 TZ=Pacific/Kiritimati`:** before the run,
  three generated files are changed:
  - `bibliotek/manifest.yaml`: one byte appended (as before);
  - `Sources/GikhCore/Generated/CompiledBibliotek.swift` and the last wrapper `.swift` file by path: one ASCII
    letter near the middle changes case, so the size stays the same.

  Run 2 must exit non-zero and name all three. No other line of its output may mention a path under `Sources/` or
  `bibliotek/`. The copy must be unchanged afterwards.
- **Why this proves the same:** BG §14 and the generator spec table say `--check` "names each differing file". So
  "exactly the three changed files are named" means every other generated file is byte-identical under the other
  locale, time zone and path, which is what old run 2 proved. It also shows that `--check` notices a changed byte,
  which is what old run 3 proved.
- **It is stronger in two ways:** a same-size change in the middle of a file defeats a check that compares only
  sizes, prefixes or suffixes; and naming all three files defeats an implementation that stops at the first
  difference.
- **What it gives up:** it relies on `--check` reporting every difference, which the spec requires. A pathological
  implementation that reports at most three differences would hide a fourth.
- The two runs read different trees, so they run in parallel (`&`, `wait`). The checks that nothing was written
  (tree digest, git porcelain) are unchanged.

**Cost:**
- CPU drops by a third (2 runs instead of 3).
- Wall time on an idle machine is about one run (~2.5–3 min) instead of three in a row.
- On this machine, under load average ~250, it took 22 min 17 s, because with that load parallel runs gain
  nothing.

**Considered and not done:** a release build of `gikh` for W08.4. It would need a second, optimized build of
swift-syntax in every `check.sh` run, which costs more than it saves once and is very slow under load.

**Is the time acceptable for every full `check.sh`?** With the change, yes: one generation's wall time. It
is the only way to prove the criterion against the real generator.

## 5. Runs against the implementer's state

All runs used `GIKH_ROOT=/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w08b/tree`, the scratch tree of §3 with my
scripts and goldens, which are byte-identical to this workspace's (`cmp`). The scripts ran unmodified, with no
step variants.

**How they were run:** each script was started with `nohup bash -c '…' > $S/<id>.log &` from a foreground call.
I then waited in foreground loops of at most 9.5 min (`grep` for the exit line, `sleep 10`), so no tool call went
over 10 minutes and nothing was cut short. Logs: `$S/W08.1.log`, `$S/W08.2.log`, `$S/W08.3.log`, `$S/W08.4.log`,
`$S/rest.log` (`$S` = `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w08b`).

**W08.1**
- Command: `GIKH_ROOT=$S/tree GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a bash scripts/checks/W08.1.sh`
- Exit 0, 22:11:35–22:20:20 (8 min 45 s).
- Tail:
```
✔ Test run with 55 tests in 8 suites passed after 0.123 seconds.
55 W08_1_ tests ran and passed
NoteTool fixture: syntactic table and yaml equal their goldens
cli: scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold
swiftui: scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold
charts: scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold
swiftdata: scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold
viewer: scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold
to-hybrid smoke: Tests/Fixtures/W08/audit-build/Sources/קליענט/main.gikh (fixture (no example app is committed in Mode B yet)): exit 0, one line per .gikh line, no #sourceLocation header
gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
```
- Not exercised in this run: the `gikh to-english` path for an app with no `.mode-a` (no app is committed in Mode B
  yet).

**W08.2**
- Command: `GIKH_ROOT=$S/tree bash scripts/checks/W08.2.sh`
- This run was the version before step 5b (§10); the current W08.2.sh has not been run yet.
- Exit 0, 22:20:28–22:21:18.
- Tail:
```
--suggest: output, suggested.yaml and candidates.yaml equal the expected files; canonical.yaml SHA-256 1657b762f503d45eb912ab502d40c1e6c0b1dfcf941f05623b3b628452f160c2 and mtime unchanged; the second run changes nothing
W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
```

**W08.3**
- Command: `GIKH_ROOT=$S/tree bash scripts/checks/W08.3.sh`
- Exit 0, 22:21:18–22:24:27.
- Tail:
```
7 W08_3_ tests ran and passed
gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2
```

**W08.4**
- Command: `GIKH_ROOT=$S/tree bash scripts/checks/W08.4.sh` (the scratch tree is not a git tree, so the tar copy path ran)
- Exit 0, 22:24:27–22:46:44 (22 min 17 s, load average 200–290).
- Tail:
```
gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (786 wrapped, 63 unwrapped (23 no-rename-needed, 39 missing-words, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
```

**Not run:** the git-tree copy path of W08.4, which the original author's mock run covered. It is unchanged by
me except for the copy's location in the script.

**No spurious build failure occurred.** The disk was full (330 MiB free) when I started. I reported it to team-lead
and deleted nothing. Space came back (22 GB) before any build.

## 6. For the future: goldens that depend on the lexicon and selection

The W08.1 goldens pin their inputs, so W08.1 keeps passing after the library, lexicon or selection change. They
then describe the old state, though. After W08 merges, the translator's words and four more types enter the
selection and the library is regenerated, so the goldens will be regenerated once.

**Per app, in `Tests/Fixtures/W08/apps/<a>/`:**

| File | Depends on | Changes when |
|---|---|---|
| `config.yaml`, `manifest.yaml`, `macros-and-selectors.yaml`, `selection.yaml` | copies of `bibliotek/…` | the library is regenerated or the selection changes |
| `lexicon/{canonical,suggested,candidates}.yaml` | copies of `lexicon/…` | the translator's words arrive |
| `scan.table.txt` | config, manifest, macros-and-selectors, lexicon, the Mode A sources and the SDK | any of those changes |
| `scan.yaml` | everything `scan.table.txt` depends on, plus `selection.yaml` (senses, D-0064 item 2, because `--selection` is given) | any of those changes |
| `scan.diff` | everything `scan.table.txt` depends on, plus `selection.yaml` | any of those changes |
| `sources.sha256` | only the Mode A sources | `.mode-a/<a>` changes; W08.1 then fails with `Mode A sources of <a> changed`, which is a separate reason to regenerate |
| `anchors.txt` | nothing | never; it is locked and never regenerated |

An SDK change also makes W08.1 fail (`SDK changed`) and requires regeneration.

**Regeneration**, in the merged tree after the library is regenerated, as a reviewed lock change:
```
NO_COLOR=1 GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a scripts/w08-goldens.sh --replace
```
To stay under a 10-minute tool limit, run it in pieces with `W08_APPS="cli swiftui"`, then `W08_APPS="charts swiftdata"`,
then `W08_APPS=viewer` (about 2 min per app here). Then:
1. Update the lock and `evidence/W08/checks-before-lock.sha256`.
2. Have the reviewer compare the tables again (plan §2.2).
3. Run W08.1.

## 7. Choices no decision settles (for the orchestrator to record)

1. **`scan.diff` header:** W08.1 and `w08-goldens.sh` run every scan in `$ROOT` and give the selection relative to it,
   so the golden header is `--- Tests/Fixtures/W08/apps/<a>/selection.yaml`. I rejected the implementer's `cd $G`
   form (§1 (1)).
2. **to-hybrid smoke:** it falls back to the locked W08.3 Mode B fixture while no example app is committed in Mode B.
   It now checks the line count, the absence of the `#sourceLocation` header, and that the output differs from the
   input (§1 (3)).
3. **W08.4:** two generations instead of three. The negative control is folded into the locale/path run with three
   seeded changes, two of them same-size, and both runs go in parallel (§4). The plan's §5 list is still covered;
   the negative control was an extra already (checks-report "Ambiguities" item 9).
4. **`W08_APPS`** in `w08-goldens.sh`, so the goldens can be made in pieces.

## 8. Files added or changed (this workspace only)

- `scripts/checks/W08.1.sh` (changed: fixes 1–3, `NO_COLOR`, `MODE_A`)
- `scripts/checks/W08.2.sh` (changed: `NO_COLOR`; step 5b, §10 — not yet run)
- `scripts/checks/W08.3.sh` (changed: `NO_COLOR`)
- `scripts/checks/W08.4.sh` (changed: §4, `NO_COLOR`, `.jj` excluded from the tar copy)
- `scripts/w08-goldens.sh` (changed: fixes 1–2, `NO_COLOR`, `W08_APPS`, note on `--out`)
- `Tests/Fixtures/W08/apps/{cli,swiftui,charts,swiftdata,viewer}/…` (55 new files)
- `evidence/W08/checks-before-lock.sha256` (new: 5 scripts and 55 goldens)
- `evidence/W08/checks-fix-report.md` (this report)

I wrote nothing in `.worktrees/w08-impl` and ran no jj or git command that writes.

## 9. Pre-lock review of the goldens (plan §2.2)

The plan requires this comparison before locking. Inputs:

- the five `scan.table.txt` in `Tests/Fixtures/W08/apps/<a>/`;
- the design's experiment scans `evidence/W08/experiments/{cli,swiftui}-scan.table.txt` (E8; made by the design's
  reference implementation `scanref.py`, empty manifest);
- the hand-written `.mode-a/<a>/SYMBOLS.md` (all five);
- the apps' Mode A sources themselves (grep, `.build` excluded).

I read the implementer's §7 and the reviewer's §3.3/F5 as claims to check, not as conclusions. All of this was
done by reading and small Python comparisons; nothing was built. The scripts are in
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w08b/cmp/`: `rows.py` (table vs table), `status.py` (status vs pinned
manifest), `hand.py` (hand list → table), `rev.py` (table → hand list).

### 9.1 Against the experiment scans (cli, swiftui): rows keyed by namespace and signature, kind and count compared

Statuses differ by design: the experiment ran with an empty manifest, so every row there is `not-selected`. Statuses
are checked separately in §9.2.

**cli:** 151 experiment rows, 148 golden rows.

| Difference | Explanation | Verified by |
|---|---|---|
| exp only: `Foundation FileHandle`, `Foundation.FileHandle standardError`, `…write(_:)` | The Mode A source changed after E8. The W09 preparation removed `#if DEBUG FileHandle.standardError.write(Data(S.utf8)) #endif` from `cli/Sources/FileLoader.swift`. | `evidence/W09/prepared/only-strings-and-comments-changed.txt` line 2; `grep FileHandle .mode-a/cli/Sources` → none |
| counts: `Foundation Data` 4→3, `Foundation.Data init(_:)` 3→2, `Swift.String utf8` 3→2 | The same removed line spelled `Data(…)` and `.utf8` once each. | same |
| count: `Foundation.URL lastPathComponent` 5→4 | Probably an interpolation inside the removed string `S`, whose text the prepared diff hides. 4 uses remain: `Commands.swift:25`, `:158` and `FileLoader.swift:54` (twice). | inferred, not proven |
| exp `Foundation.String.Encoding utf8` → golden `Swift.String.Encoding utf8` | D-0068 item 2: the namespace comes from the enclosing type's extension (`String`, home module Swift). This matches BG §6.2 and the manifest. | manifest entry `Swift.String.Encoding` |
| exp `? filter(_:)` (unresolved) → golden `Swift.Array filter(_:)` | D-0068 item 3: host-type fallback for a member of an underscored protocol. | design E8 lists it as unresolved; golden resolves it |

**swiftui:** 268 rows each.

| Difference | Explanation |
|---|---|
| `? filter(_:)` → `Swift.Array filter(_:)` | as above |
| `? bounce` → `Symbols.SymbolEffect bounce` | the design report says it stays unresolved "until step 3c extracts" Symbols; the implementation extracts it |

No other row, kind or count differs.

### 9.2 Status column against the pinned inputs (all five)

Each golden row's status and first note were re-derived from that app's pinned `manifest.yaml` using TL §3.5's
table:

- an entry → `covered wrapped`;
- an unwrapped item with reason `no-rename-needed` → `covered`;
- an unwrapped item with any other reason → `untranslated` with that reason;
- a namespace of `?` → `unresolved`;
- a macro or selector → dictionary 5;
- anything else → `not-selected`.

Results, as rows: mismatches:

- cli 148: 0
- swiftui 268: 0
- charts 263: 0
- swiftdata 210: 0
- viewer 241: 0

My first run of the script flagged `Swift print(_:separator:terminator:)` (variadic) twice. That was my script's
error: TL's table puts every reason other than `no-rename-needed` under `untranslated`, so the golden is right.

The only `not-selected` rows are the implementer's four `+` items (5 rows):

- `Foundation.CGPoint y` (swiftui)
- `Foundation.NSRange init(_:in:)` (viewer)
- `SwiftUI.App init()` (swiftdata)
- `SwiftUI.DismissAction callAsFunction()` (swiftui, swiftdata)

The only `unresolved` row is `? sin(_:)` (charts): the index records it as Darwin `sin` (`WeatherStore.swift:30–34`),
which is in no config group. That is correct behaviour, as stated by the implementer and the reviewer.

### 9.3 Hand lists → tables: every backticked identifier of SYMBOLS.md that is no namespace component, base name or label of any row

| App | Identifier(s) | Why it is not a row | Verified by |
|---|---|---|---|
| all | keywords and syntax (`if let else guard do try catch throw throws async static private final mutating some any as case switch set get nil true false self escaping objc selector import func var where`, `@main`, `#if DEBUG`, `main`) | not symbols; TL scans names, not keywords; `@main` is an attribute | — |
| all | project names (`TokenKind`, `Pane`, `FileNode`, `WeatherStore`, `Author`, `Book`, `Tag`, `$store`, `$book`, `_draft`, key paths `\.color` …) | the project's own declarations are not framework symbols | — |
| all | string contents (SF Symbol names `basket`, `leaf`, `fork.knife` …, `"n"`, `"a"..."z"`, `"\u{05F4}"`, `ARGUMENTS:`/`OPTIONS:`/`USAGE:` help text) | strings | — |
| all | generic parameters and implicit types (`Element`, `T`, `Root`, `Type`, `Optional`, `Void`, `KeyPath`, `Range` via `1...5000`, `Dictionary`, `Substring`, `ArraySlice`, `RawRepresentable`/`rawValue` of raw-value enums, `(key, value)`) | never spelled as a framework name, or an implicit occurrence (TL §3.3 1a) | grep of sources: not spelled (viewer `Dictionary`, `Substring`, `ArraySlice`, `UTF8View`, `Binding`: 0 hits in Sources/Support) |
| cli | `FileHandle`, `standardError` | stale hand list (code removed in W09 prep) | §9.1 |
| cli | `URLResponse` | inferred tuple element of `data(from:)`; `HTTPURLResponse` is spelled and is a row | E8, reviewer F5 table |
| cli | `isNewline` | not in the sources (hand-list error) | `grep isNewline .mode-a/cli/Sources` → none |
| swiftui, viewer | `ButtonStyle` (`.plain`, `.borderless`) | resolve to `PrimitiveButtonStyle`, which is a row (`SwiftUI.PrimitiveButtonStyle borderless`) | golden rows |
| swiftui | `KeyEquivalent` | implicit literal conversion of `"n"` | E8 |
| swiftui, viewer | `Namespace.ID`, `ID` | inferred | — |
| swiftui, charts, viewer | `Observation`, `Observable`, `ObservationRegistrar`, `@ObservationIgnored`, `@ObservationTracked` | a module name, or parts of the `@Observable` / `@Model` macro expansion; the macros are covered through dictionary 5 | golden `dictionary 5` rows |
| charts | `Anchor<CGRect>` | inferred type of the `GeometryProxy` subscript argument | — |
| charts, swiftdata | `Edge` (`.bottom` via `edge:`) | the API's parameter type is `VerticalEdge`; the golden has `SwiftUI.VerticalEdge bottom` | golden rows |
| charts | `Material` | `.regularMaterial` is `SwiftUI.ShapeStyle regularMaterial`, a row | golden row |
| charts | `fontWeight(_:)`, `Font.Weight`, `.regular`, `.title2`, `first(where:)`, `Binding.wrappedValue` | **not in the sources** (hand-list errors or a stale list): `grep -F` for each in `.mode-a/charts/Sources` → 0 files | grep |
| swiftdata | `Color` | the colours used are `ShapeStyle` statics (`SwiftUI.ShapeStyle red/yellow/secondary` are rows) | golden rows |
| swiftdata | `IndexSet` | inferred type of `.onDelete { offsets in … }` | `grep IndexSet` → none |
| swiftdata | `wrappedValue` (on `Binding`) | not spelled (`Binding(get:set:)` is a row) | grep → none |
| viewer | `CommandLine`, `DirectoryEnumerator`, `allObjects`, `enumerator(at:…)`, `zip`, `exit`, `allSatisfy`, `joined(separator:)`, `String(format:_:)`, `String(contentsOfFile:encoding:)`, `URL(fileURLWithPath:)`, `URL.path`, `print(_:_:separator:)`, `allCases` | only in `viewer/Harness/main.swift`, which no Xcode target compiles, so the index never sees it (implementer §7(b), reviewer §3.3) | grep: `S=0 H>0` for each |
| viewer | `NSTextStorage` | inferred type of `textView.textStorage` | implementer §7(b) |
| viewer | `FileDocumentWriteConfiguration` | spelled as the typealias `WriteConfiguration`, row `SwiftUI.FileDocument WriteConfiguration` | golden row |
| viewer | `UTF8View` | inferred type of `.utf8`; `Swift.String utf8` is a row | golden row |

### 9.4 Tables → hand lists: rows whose base name (or, for an initializer, type) appears nowhere in SYMBOLS.md

12 rows. Each is a real use in the sources that the hand list omitted:

| App | Row | Source |
|---|---|---|
| cli | `Foundation.Date.ISO8601FormatStyle day()` | `Commands.swift:154` `.iso8601.year().month().day()` |
| cli, viewer | `ObjectiveC.NSObject init()` | `DateFormatter()` (cli `Commands.swift:144`); `Coordinator()` of an `NSObject` subclass (viewer `SourceTextView.swift:39`) |
| swiftui | `SwiftUI.Font title` | `.font(.title)` |
| swiftui | `SwiftUI.View modifier(_:)` | `Styling.swift:17` |
| charts | `Swift.Array append(_:)` | `WeatherStore.swift:36` |
| charts | `Swift.Sequence Element` | `Models.swift:92` `KeyPath<Element, Double>` in an extension (the associated type) |
| swiftdata | `Foundation.CGFloat infinity` | `SummaryView.swift:27` `.infinity` |
| swiftdata | `Swift.Bool toggle()` | `BookDetailView.swift:50` |
| swiftdata | `SwiftUI.Scene defaultSize(width:height:)` | `LibraryApp.swift:16` |
| viewer | `Foundation.CGSize init(width:height:)` | `SourceTextView.swift:25` `NSSize(width: 12, height: 12)` |
| viewer | `Swift Void` | `PaneViews.swift:30–31` `() -> Void` |

The other rows' base names all occur in the hand lists. E8 explained the systematic differences in form:

- declaring types: `Collection.map`, `BidirectionalCollection.last` …;
- full declaration signatures: `CommandConfiguration.init(commandName:abstract:usage:…)`;
- implemented requirements: `View.body`, `ParsableCommand.configuration` …

Those are what BG §5 selects by. I did not check every count against a hand count.

### 9.5 Review F5 (`CGPoint` x/y) checked, and its exact effect on the goldens

The reviewer is right. In the implementer's index dump (`tmp/w08-impl/out/swiftui.dump`), every `c:@S@CGPoint@FI@x|y`
occurrence in swiftui is an argument label of `CGPoint(x:y:)`:

- `Styling.swift` 101:31/47, 102:39/55, 104:39/55.

Lines 103 and 105 (`x: bounds.midX ± sway`) record none, presumably a different overload. Two more occurrences
come from the same artifact: `PlateStudioView.swift` 116:40 is the `width:` label of `CGSize(width:height:)`, and
its `height:` label gives the same for `height`. So these swiftui rows are pure label artifacts:

- `Foundation.CGPoint x` (covered, 3) and `Foundation.CGPoint y` (untranslated `not-selected`, 3, and a `+` line in
  `scan.diff`);
- one of the 3 occurrences each of `Foundation.CGSize width` and `height`.

charts' `Foundation.CGPoint x` (2) is a real member use (`ExplorerScreen.swift:61`). viewer's
`NSSize(width: 12, height: 12)` records no field references; that is a Swift overlay initializer, not the Clang
memberwise one.

This conforms to TL §3.3 as written, which records every index occurrence. It is not what a reader means by a
"used member". If the orchestrator adopts the reviewer's remedy (skip a C-field reference at an argument label of
an initializer call of that struct), exactly these rows change, all in swiftui:

- `scan.table.txt`: the `CGPoint x` and `CGPoint y` rows go; `CGSize width`/`height` counts drop 3→2; the summary
  and module heading counts change;
- `scan.yaml` and `scan.diff`: the `CGPoint y` (and `x`) items go.

### 9.6 Can the goldens be trusted as expected output?

**Yes, as a record of TL §3 behaviour, with one named exception.**

What supports that:

- Every difference from the independent experiment scans is explained by a documented source change or a recorded
  decision (D-0068 items 2 and 3).
- Every status follows from the pinned manifest by TL §3.5.
- Every hand-list identifier that is not a row is explained. Most are keywords, project names, strings, implicit
  or inferred types, the unindexed Harness, or hand-list errors. Six charts identifiers do not occur in the sources
  at all.
- Every row not named in a hand list is a real use, found at a source line.

The exception is the F5 label artifact in swiftui (§9.5): 2 rows and 2 counts. It conforms to the spec but has no
meaning. The orchestrator should decide F5 before locking. If it is accepted, the regeneration round fixes those
rows; if not, they stay as pinned behaviour, recorded as known.

Limits of this review:

- counts were compared only against E8 (cli, swiftui), not hand-counted;
- charts, swiftdata and viewer have no independent experiment scan, only the hand lists and the source greps;
- `scan.yaml` and `scan.diff` were not reviewed line by line. They are derived from the same rows: the W08.1 step 7
  self-diff and the W08_1_ suites tie them to the table.

## 10. Review F11: answers

**W08.2 step 5 is vacuous while dictionary 4 is empty: fixed.**

- I added step 5b. When step 5 on the real lexicon reports `0 suggested`, the script takes the first two words that
  step 5 printed as `no proposal`.
- It writes a scratch dictionary 4 that proposes a nonsense placeholder for each (`גלימבער`, `גלימבערן`; the script
  checks that they do not already occur in the real lexicon).
- It runs `--suggest` on a fresh copy of the real lexicon and requires:
  - `suggested: <w> = <placeholder> (candidates: 1)` for each word;
  - the placeholders present in `suggested.yaml` and `candidates.yaml`;
  - `canonical.yaml` byte-identical, with the same mtime, size and inode;
  - exactly `candidates.yaml` and `suggested.yaml` changed.
- So the real lexicon's canonical guarantee is tested with real writes.
- Once the real dictionary 4 proposes something, step 5 itself writes, and 5b is skipped.
- **Not yet run:** there is no `gikh` binary right now (w08-impl's `.build` has none; the scratch build was
  removed to save disk), and the team lead asked me not to build for this round under load average ~430.
- Risk: the placeholders might fail the lexicon's orthography check. If so, W08.2 fails with its own message and I
  change the placeholder.
- It runs in the regeneration round, before the lock, together with W08.1–W08.4. W08.2's hash in
  `checks-before-lock.sha256` is updated now; the list is refreshed again then.

**The W08.1 goldens are the implementation's own output apart from 16 anchor lines: no script change.**

- That is how the plan defines them (§2.2: generated at implementation time, then reviewed, then locked), and a
  locked golden pins regressions by nature.
- What makes them trustworthy as expected output is the independent review the plan demands. §9 is that review: it
  compares against E8's reference implementation, the pinned manifest via TL's table, the hand lists, and the
  sources.
- More anchors would add little: `anchors.txt` is locked and only checks presence. The reviewed whole tables are a
  stronger pin.
- The one row group found wrong in meaning (F5) is listed in §9.5 for a decision.

## 11. Regeneration after task 0116 (commit 6eaa06ac)

### 11.1 How

1. **Rebase.** The workspace commit was rebased onto `6eaa06ac` (`jj rebase -r @ -d 6eaa06ac`, at the team lead's
   instruction; my rules file forbids jj writes, the lead's brief overrode it for this step). Before rebasing I
   checked that `6eaa06ac` holds none of my paths (only the locked `apps/{cli,swiftui}/anchors.txt` and
   `evidence/W08/checks-report.md`), so nothing could conflict. Afterwards all five scripts were byte-identical to
   the copies saved before (`cmp`), and so were the 55 goldens.
2. **Build.** `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors` in the workspace → `Build complete!`
   (300 s, load average ~250).
3. **Mode A moved during the first attempt.** A first regeneration (08:58–09:06 local) used the live
   `/Users/yankee/Documents/Projects/gikh/.mode-a`. At 09:08:43 another lane rewrote 10 files there in one batch,
   and W08.1 run 1 then failed correctly with `Mode A sources of charts changed since the goldens were made`. I
   stopped the runs and reported it to the team lead.
4. **Frozen snapshot.** I froze the sources at 17:14:47 UTC with
   `rsync -a --exclude .build --exclude DerivedData --exclude '*.xcodeproj' --exclude .DS_Store .mode-a/ $S/modea/`
   (`$S` = `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w08b`). Nothing in `.mode-a` was newer than 09:09
   local at that moment.
5. **Goldens.** Regenerated from that snapshot:
   `GIKH_ROOT=<workspace> GIKH_MODE_A_DIR=$S/modea bash scripts/w08-goldens.sh --replace` (09:14–09:20 local, all five
   apps, exit 0).
6. **Checks.** Every check ran twice against the same snapshot (§11.4).

**Consequence:** the `sources.sha256` goldens pin the sources as of 09:08:43 local on 2026-11-30. W08.1 against the
live `.mode-a` passes only while W09 leaves `Sources/`, `Harness/` and `Support/` of the apps alone. Any change there
needs the regeneration command of §6 in a reviewed lock change (the plan's own rule, §2.2).

### 11.2 What changed against my previous set (made 2026-11-29 from the implementer's tree), and why

| Golden | Apps | Change | Why |
|---|---|---|---|
| `config.yaml`, `macros-and-selectors.yaml`, `lexicon/canonical.yaml` | all | none | — (canonical is the user's; unchanged as required) |
| `selection.yaml` | all (identical copies) | +5 items: `Charts AxisMarkValues`, `Charts MarkDimension`, `Charts.AnnotationOverflowResolution Strategy`, `SwiftUI Angle`, `Foundation.CGPoint y` | the four D-0063 types and D-0069 item 4's `CGPoint y` entered the selection (854 symbols); D-0072 item 4 keeps the `CGPoint y` wrapper although it is not a member use |
| `manifest.yaml` | all (identical copies) | +44 entries, −40 lines: the 39 `missing-words` unwrapped symbols became entries, plus the 5 new selection items; `fallbackTasks` lost `{class: untranslated, task: "0096"}` | the translator's words (in `suggested.yaml`) cover every formerly missing word; no unwrapped symbol has fallback class `untranslated` any more, and BG §16 (`fallbackTasks` lists only the classes used) drops it. Left unwrapped: 23 `no-rename-needed`, 1 `variadic` |
| `lexicon/suggested.yaml`, `lexicon/candidates.yaml` | all | additions only (268 and 413 diff lines, 0 removed) | the translator's words (task 0116 lane) |
| `sources.sha256` | swiftui, charts, swiftdata, viewer | 6 files | the 09:08:43 edit (§11.1), checked against the implementer's copies of yesterday's sources (`tmp/w08-impl/apps/<a>`): every GUI app's `App` got `init() { UserDefaults.standard.set(true, forKey: "AppleTextDirection") }` (swiftdata: the line added to its existing `init()`); swiftui `ContentView.swift:67` gained `.navigationSplitViewColumnWidth(min: 200, ideal: 240)`; viewer `PaneViews.swift:9` `workspace.panes.reversed()` → `workspace.panes`. (`project.yml` gained `developmentLanguage: yi`; not hashed, no scan effect) |
| `scan.table.txt`, `scan.yaml` | all | see the row list below | as listed |
| `scan.diff` | all | `-` lines for the 5 new selection items in every app that does not use them; swiftui: the old `+ CGPoint y` becomes `- CGPoint x` and `- CGPoint y`; new `+` lines for the new uses below | the scan never emits enclosing types by default (D-0069), so the four types show as `-`; F5 removes swiftui's only `CGPoint` x/y "uses" |

**Rows of `scan.table.txt`, compared by namespace and signature** (status, kind, count, note):

The same changes appear item for item in `scan.yaml`, both in the items and in the comments.

- **All apps: 48 rows go from `untranslated … missing-words` to `covered … wrapped`**, with the same kind and count:
  cli 7, swiftui 14, charts 15, swiftdata 7, viewer 5. These are exactly the old `missing-words` rows; none is left.
- **swiftui, F5 (0116, D-0081 item 1), exactly as the implementer predicted:**
  - `Foundation.CGPoint x` (covered, 3) and `Foundation.CGPoint y` (not-selected, 3) are gone;
  - `Foundation.CGSize width` and `height` drop from 3 to 2 uses (the `width:`/`height:` labels of
    `CGSize(width:height:)` at `PlateStudioView.swift:116`).
  
  charts' `Foundation.CGPoint x` (2, real member uses) stays.
- **From the 09:08 source edit, not from 0116:**
  - swiftui, charts, swiftdata, viewer: + `Foundation UserDefaults` (type), `Foundation.UserDefaults standard`,
    `Foundation.UserDefaults set(_:forKey:)`, all `untranslated not-selected` (the type also has `words: defaults`).
    **Flag for W09:** these three symbols are not in the selection, so the apps' new `init()` stays English in Mode B
    until W07's selection gains them and the word `defaults` gets a lexicon entry.
  - swiftui, charts, viewer: + `SwiftUI.App init()` (`not-selected; implements: requirement`), the new
    `init()`. swiftdata already had it. D-0069 item 5 left it to W07 to classify `no-rename-needed`.
  - swiftui: + `SwiftUI.View navigationSplitViewColumnWidth(min:ideal:max:)` (covered), the new call.
  - viewer: − `Swift.BidirectionalCollection reversed()` (covered, 1); the call was removed.
- **Headings and summary lines** change accordingly:

| App | Summary before | Summary after |
|---|---|---|
| cli | 148 symbols, 140 covered, 8 untranslated | 148, 147, 1 |
| swiftui | 268, 252, 16 | 271, 266, 5 |
| charts | 263, 247, 16 | 267, 262, 5 |
| swiftdata | 210, 200, 10 | 213, 207, 6 |
| viewer | 241, 235, 6 | 244, 239, 5 |

**Not changed:** NoteTool fixtures and every locked file.

### 11.3 Answer to the expectation "only the swiftui scan table changes for F5"

For F5 itself, the expectation holds exactly: the only rows that moved for any reason other than the translator's
words and the 09:08 source edit are the four swiftui `CGPoint`/`CGSize` rows, as predicted. Everything else that
changed is one of these:

- the regenerated library and lexicon: 48 status changes; the 5 new selection items showing as `-` in
  `scan.diff`; the copied input files;
- the Mode A edit of 09:08 (§11.2), which is not part of 0116.

0116's other items (audit initializer rows, `audit` exit 2 with no Mode C, `--add` refusing keyword words, generic
specializations in the syntactic scan) do not touch the app goldens: the app scans use index resolution and no
audit.

### 11.4 Runs (each twice, against the workspace at 6eaa06ac plus my files, Mode A = the snapshot)

Commands: `GIKH_ROOT=<workspace> GIKH_MODE_A_DIR=$S/modea bash scripts/checks/<id>.sh`, in the order W08.1–W08.4, twice, started with `nohup` and waited on in foreground loops (each under 10 min). The run was against the snapshot of 17:14:47 UTC (sources as of the 09:08:43 rtl-probe batch). It proves that the scripts and the tool agree; it is not the set that gets locked (§12). Logs: `$S/runs.log`, `$S/r{1,2}-W08.N.log`.

```
== W08.1 run 1 start Mon Nov 30 09:20:49 PST 2026
== W08.1 run 1 exit=0 Mon Nov 30 09:32:18 PST 2026
== W08.2 run 1 start Mon Nov 30 09:32:18 PST 2026
== W08.2 run 1 exit=0 Mon Nov 30 09:32:43 PST 2026
== W08.3 run 1 start Mon Nov 30 09:32:43 PST 2026
== W08.3 run 1 exit=0 Mon Nov 30 09:37:44 PST 2026
== W08.4 run 1 start Mon Nov 30 09:37:44 PST 2026
== W08.4 run 1 exit=0 Mon Nov 30 09:43:11 PST 2026
== W08.1 run 2 start Mon Nov 30 09:43:11 PST 2026
== W08.1 run 2 exit=0 Mon Nov 30 09:46:03 PST 2026
== W08.2 run 2 start Mon Nov 30 09:46:03 PST 2026
== W08.2 run 2 exit=0 Mon Nov 30 09:46:15 PST 2026
== W08.3 run 2 start Mon Nov 30 09:46:15 PST 2026
== W08.3 run 2 exit=0 Mon Nov 30 09:47:06 PST 2026
== W08.4 run 2 start Mon Nov 30 09:47:06 PST 2026
== W08.4 run 2 exit=0 Mon Nov 30 09:51:39 PST 2026
```

Last line of each:
```
run 1 W08.1: gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
run 1 W08.2: W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
run 1 W08.3: gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2
run 1 W08.4: gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
run 2 W08.1: gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
run 2 W08.2: W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
run 2 W08.3: gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2
run 2 W08.4: gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
```

All 8 exit 0. The second run of each check passed against the same goldens without a change, so the goldens are stable. W08.4 took 5 min 27 s and 4 min 33 s (load average 180–450 earlier, lower then).


### 11.5 W08.2 step 5b, revised

**Why it was revised.** After 0116 the real manifest has no `missing-words` symbol left, so `--suggest` on the real
lexicon gets no words at all. The first version of 5b took its words from step 5's `no proposal` lines, found none,
and printed "nothing to test". That was vacuous again.

**What 5b does now:**
- It always uses two invented English words, `zymurgy` and `quillwort`, given through a scratch `--from-scan`
  YAML (TL §5.4.2 step 1 reads only the `; words: ` lines).
- A scratch dictionary 4 proposes placeholders for them (`גלימבער`, `גלימבערן`). The script first checks that none
  of the four strings occurs in the real lexicon.

**What it requires:**
- both `suggested: <w> = <y> (candidates: 1)` lines in the output;
- the placeholders present in `suggested.yaml` and `candidates.yaml` of the copy;
- `canonical.yaml` byte-identical, with the same mtime, size and inode;
- exactly `candidates.yaml` and `suggested.yaml` changed.

It runs whenever step 5's summary says `0 suggested`.

**First trial:** `GIKH_ROOT=<workspace> bash scripts/checks/W08.2.sh` → exit 0, with the line
`--suggest on a copy of the real lexicon with a scratch dictionary 4: 2 suggestion(s) written to suggested and candidates; canonical.yaml byte-identical and untouched`.

**Not checked:** a mutant run that shows 5b failing on a changed `canonical.yaml`. The comparison code is the same
pattern as step 5's, which the first author validated against a mock.

### 11.6 W08.3 steps for 0116's F1 and F2 (0116 review N4; tests report §5 item 4)

I added two steps to W08.3. They reuse step 2's build of the `audit-build` copy.

**Step 6 (F2, D-0072 item 3).**
- The script finds the copy's `index/store` directory under `.build` and checks that no Mode C file lies under it
  (an internal guard).
- It then runs `gikh audit --compiled <that store> …`.
- Required: exit 2 and a message.

**Step 7 (F1, D-0072 item 2).**
- One Mode B line is appended to the copy's `main.gikh`:
  `‏⁧לאָז ⁦d⁩ = ⁦Dictionary⁩<⁦String⁩, ⁦Int⁩>(⁦uniqueKeysWithValues⁩: [(⁨"a"⁩, 1)])⁩`.
  English names sit in isolates, so Mode C keeps them English. `gikh verify` passes it, and `gikh fmt` leaves it
  unchanged (prototype in `$S/f1/`).
- The copy is rebuilt with `--enable-index-store` (incremental; only the client).
- The audit must:
  - exit 1;
  - list `Swift.Dictionary init(uniqueKeysWithValues:)` at `Sources/קליענט/main.gikh:4`;
  - still list the three rows of step 3.

The header comment and the final line mention both steps.

**First trial:** `GIKH_ROOT=<workspace at ac6a6c89> bash scripts/checks/W08.3.sh` → exit 0 (`$S/w083-try.log`), last line:
`… no index store: exit 2; index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed`.

**Not proven:** I did not run a binary from before 0116 to show that steps 6 and 7 fail without the fix. The test
level (`W08R_1`, `W08R_2`) covers that.

**Not added:** the optional W08.2 step for F3 (`--add` refusing a keyword word). `W08R_3` already covers it through
the executable. 0121's two new shapes (next-line first trailing closure; type-sugar callee) are not in W08.3
either: they would fail until 0121 lands. They could be added the same way as step 7 in the lock round, if you
want them at script level too.

## 12. For the orchestrator to record

1. **W08.1 pins the Mode A sources by hash** (`apps/<a>/sources.sha256` over `Sources/`, `Harness/`, `Support/`). Any
   later edit of an app's sources makes W08.1 fail with `Mode A sources of <a> changed since the goldens were
   made`. It then needs a reviewed regeneration of the goldens (`scripts/w08-goldens.sh --replace`, §6) and a
   lock change. The same applies when the SDK changes (`sdkVersion`).
2. **Time for one full regeneration plus the double run,** measured on this machine:

   | Step | Measured | Load average |
   |---|---|---|
   | `swift build --build-tests` after a rebase | 5 min | ~250 |
   | `w08-goldens.sh --replace`, all five apps | 6–9 min | — |
   | W08.1 | 3–11 min | — |
   | W08.2 | 0.5 min | — |
   | W08.3 | 1–5 min (now with step 7's incremental rebuild) | — |
   | W08.4 | 4.5–7.5 min; 16 min at load ~100; 22 min at load ~250 | — |

   One regeneration plus two runs of W08.1–W08.4 is about **40 min on a quiet machine and up to 1.5 h under heavy
   load.** Run it with `nohup` and foreground waits, since each tool call is limited to 10 min.

## 13. Baseline at ac6a6c89 with the final live `.mode-a` (D-0089)

**This is the baseline, not the locked set.** One more regeneration follows when the team lead sends the task 0121
merge commit (§13.3).

### 13.1 How

- **Rebase.** The workspace commit was rebased again, onto `ac6a6c89` (`jj rebase -r @ -d ac6a6c89`, the team lead's
  instruction).
  - No conflict was possible: that commit holds none of my paths except the two locked `anchors.txt` files.
  - From 6eaa06ac to ac6a6c89, nothing changed in `bibliotek/`, `lexicon/` or `Sources/` (149 changed paths, all
    tests, fixtures and evidence).
- **Mode A.** The live `.mode-a` (final since 17:08Z, D-0089) is byte-identical to my snapshot of 17:14:47Z
  (`diff -rq` with `.build`, `DerivedData` and `*.xcodeproj` excluded).
  - Each app's `sources.sha256` equals `evidence/W09/<app>/mode-a-sources.sha256` for swiftui, charts and
    swiftdata (compared as sets).
  - viewer's has two more lines, `Support/Info.plist` and `Harness/main.swift`, because W08.1 also hashes
    `Harness/` and `Support/`.
  - cli has no evidence file; its sources are unchanged since 2026-11-28.
- **Command.** One `nohup` chain, waited on in foreground loops:
  `GIKH_ROOT=<workspace> GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a bash scripts/w08-goldens.sh --replace`,
  then W08.1–W08.4, twice, with the same environment. Log: `$S/final.log`; per run `$S/f{1,2}-W08.N.log`.
- **Result.** The regenerated goldens are byte-identical to those of the snapshot run of §11 (`diff -r` against
  `$S/base1/apps`), so §11.2's list of changes stands unchanged.

```
goldens exit=0
== W08.1 run 1 start Mon Nov 30 13:51:38 PST 2026
== W08.1 run 1 exit=0 Mon Nov 30 13:55:41 PST 2026
== W08.2 run 1 start Mon Nov 30 13:55:41 PST 2026
== W08.2 run 1 exit=0 Mon Nov 30 13:55:58 PST 2026
== W08.3 run 1 start Mon Nov 30 13:55:58 PST 2026
== W08.3 run 1 exit=0 Mon Nov 30 13:57:36 PST 2026
== W08.4 run 1 start Mon Nov 30 13:57:36 PST 2026
== W08.4 run 1 exit=0 Mon Nov 30 14:13:36 PST 2026
== W08.1 run 2 start Mon Nov 30 14:13:36 PST 2026
== W08.1 run 2 exit=0 Mon Nov 30 14:17:23 PST 2026
== W08.2 run 2 start Mon Nov 30 14:17:23 PST 2026
== W08.2 run 2 exit=0 Mon Nov 30 14:17:38 PST 2026
== W08.3 run 2 start Mon Nov 30 14:17:38 PST 2026
== W08.3 run 2 exit=0 Mon Nov 30 14:18:57 PST 2026
== W08.4 run 2 start Mon Nov 30 14:18:57 PST 2026
== W08.4 run 2 exit=0 Mon Nov 30 14:26:38 PST 2026
```

Last line of each run:

```
run 1 W08.1: gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
run 1 W08.2: W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
run 1 W08.3: gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2; index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed
run 1 W08.4: gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
run 2 W08.1: gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
run 2 W08.2: W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
run 2 W08.3: gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2; index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed
run 2 W08.4: gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
```

All 8 exit 0. The new steps ran in both runs:
- W08.2 5b printed `--suggest on a copy of the real lexicon with a scratch dictionary 4: 2 suggestion(s) written …`;
- W08.3 printed `… index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed`;
- W08.1's to-hybrid smoke still uses the fixture (no app is committed in Mode B).

Timing at load average 80–100: goldens 17.5 min (including the gikh rebuild after the rebase); W08.1 4 min;
W08.2 15 s; W08.3 1.5 min; W08.4 16 min and 7.5 min. Whole chain: 13:34–14:26.

### 13.2 Rows that are new because their symbols are not selected yet (task 0125)

These come from the rtl-probe edit (D-0079, D-0089); none comes from 0116. All are `untranslated not-selected`:

| App | Rows | Source |
|---|---|---|
| swiftui, charts, swiftdata, viewer | `Foundation UserDefaults` (type; `words: defaults`), `Foundation.UserDefaults standard` (var), `Foundation.UserDefaults set(_:forKey:)` (func), 1 use each | `UserDefaults.standard.set(true, forKey: "AppleTextDirection")` in the `App`'s `init()` |
| swiftui, charts, viewer | `SwiftUI.App init()` (`implements: requirement`) | the new `init()`. swiftdata already had this row from its existing `init()` |

When 0125 lands, the three `UserDefaults` symbols enter the selection and the library, and probably the word
`defaults` enters the lexicon. Then, for each of the four GUI apps:
- these rows become `covered … wrapped`;
- the summary and heading counts change;
- `scan.yaml`'s comments change;
- the selection, manifest and lexicon copies change.

cli changes only in those input copies.

`App init()` stays `not-selected` unless W07 classifies it `no-rename-needed` (D-0069 item 5).

The other new swiftui row, `SwiftUI.View navigationSplitViewColumnWidth(min:ideal:max:)`, is already `covered`
(wrapped). It is not a 0125 row.

### 13.3 What the 0121 merge can change

0121 fixes the **audit** (next-line first trailing closure; type-sugar callee such as `[Int](repeating:count:)`).

- **The app goldens of W08.1 are `gikh scan` outputs, not audit tables,** so 0121 should change none of the 55 files.
  The library, selection and lexicon are not touched by 0121.
- **I checked the five apps' Mode A sources** for the two shapes anyway, since Mode C keeps Mode A's line structure.
  There is no line that starts with `{` after a call, and no `[T](…)`, `[K: V](…)` or `T?(…)` callee in any of
  `Sources/`, `Harness/` and `Support/` (Python scan plus `grep -nE '^\s*\{'` and `grep -nE '\]\('`: no hits). So even a
  future app audit table would not change for 0121.
- **What 0121 touches among my files is W08.3.** Its fixture rows do not use those shapes, so W08.3's existing steps
  should still pass.
- **Changes I may make in the lock round,** if the team lead wants the 0121 shapes at script level: two step-7-like
  lines, a next-line closure and `[Int](repeating: 0, count: 2)`. They would be added then.

So the lock-round regeneration is expected to differ from this baseline only:
- if 0125 has landed by then (§13.2), or
- if anything else in `bibliotek/`, `lexicon/` or the toolchain changed.

Any such difference will be listed and explained against `$S/base1/apps`, which is this baseline.

### 13.4 Clean-up

- Deleted: the workspace's `.build` (the only build directory: `find Tests scripts Spikes` shows no `.build` or
  `.swiftpm` left by the checks), the `.mode-a` snapshot `$S/modea`, and the `$S/f1` prototype.
- Kept, as small text only: the logs, `$S/old/apps` (goldens of 2026-11-29) and `$S/base1/apps` (this baseline).
- `jj st` in the workspace shows only my files as added: the 5 scripts, 55 goldens and 2 evidence files.
- `evidence/W08/checks-before-lock.sha256` has been rewritten over the final scripts and the baseline goldens.

## 14. Final regeneration for the lock: c0c581bb (0121 and 0106 merged; `.mode-a` final, D-0089)

### 14.1 How

1. **Rebase.** The workspace commit was rebased onto `c0c581bb` (`jj rebase -r @ -d c0c581bb`). That commit holds
   none of my paths except the locked `anchors.txt` files, so nothing could conflict. Afterwards the five scripts
   were byte-identical to the copies saved before (`$S/pre-c0/`), and the goldens were identical to the baseline
   `$S/base1/apps`.
2. **Regenerate and run.** One `nohup` chain, waited on in foreground loops (one heavy build at a time):
   `GIKH_ROOT=<workspace> GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a bash scripts/w08-goldens.sh --replace`
   (14:28–14:31 local, exit 0), then W08.1–W08.4 twice. Log: `$S/lock.log`; per run `$S/g{1,2}-W08.N.log`.

### 14.2 Goldens changed against the baseline (§13), and why

| Golden (all five apps; the copies are identical across apps) | Change | Why |
|---|---|---|
| `manifest.yaml` | +5 lines: a new `typeCorrections:` section with 4 items (`Foundation.CGPoint x`, `y`, `Foundation.CGSize height`, `width`; `type: "Swift.Double", cgfloat: [0]`, input `clang:CoreFoundation`) | task 0106: the regenerated library's four CGFloat corrections (D-0074 item 5, which names `CGPoint.x`, `CGSize.width` and `CGSize.height` as wrong; `CGPoint y` is the fourth; the `typeCorrections` key is D-0092 item 2), recorded in the manifest so `--generate --check` stays reproducible. `entries` and `unwrapped` are unchanged. The autoclosure rule changes the generated wrapper code, not the manifest's lists |
| `lexicon/suggested.yaml` | additions only: 18 new `english:` entries (87 diff lines, 0 removed) | task 0106: 18 more words |
| `lexicon/candidates.yaml` | additions only (146 diff lines, 0 removed) | the same words' candidates |
| everything else (`config.yaml`, `macros-and-selectors.yaml`, `selection.yaml`, `lexicon/canonical.yaml`, `sources.sha256`) and **all 15 scan outputs** (`scan.table.txt`, `scan.yaml`, `scan.diff`) | byte-identical | — |

**The scan outputs did not change.** This agrees with 0121's implementer, who found the scan and audit tables
byte-identical before and after 0121. It is also consistent with 0106:
- the new words cover no symbol the apps use that was still untranslated for a missing word;
- the type corrections change wrapper types, not which symbols are covered.

Nothing to flag.

### 14.3 Golden lines that later lock changes will touch

**Task 0125 (`UserDefaults` selected).** These are all the lines in the scan outputs, numbered as of this
regeneration:

| App | `scan.table.txt` | `scan.yaml` | `scan.diff` (`+` lines) |
|---|---|---|---|
| swiftui | 11, 24, 25 | 11, 24, 25 | 167, 276, 277 |
| charts | 73, 98, 99 | 72, 97, 98 | 108, 205, 206 |
| swiftdata | 10, 29, 30 | 11, 30, 31 | 167, 270, 271 |
| viewer | 54, 83, 84 | 54, 83, 84 | 124, 219, 220 |

In each app the three lines are:
- `Foundation UserDefaults` (type, `words: defaults`);
- `Foundation.UserDefaults set(_:forKey:)`;
- `Foundation.UserDefaults standard`.

All are `untranslated … not-selected`. When 0125 lands:
- the table and yaml lines become `covered … wrapped`;
- the `+` lines in `scan.diff` go;
- the summary line (line 1) and the `Foundation:` module heading change: table lines 6, 69, 3, 41; yaml lines 6,
  68, 4, 41;
- in all five apps, the copied `selection.yaml`, `manifest.yaml` and probably `lexicon/*.yaml` (the word
  `defaults`) change.

cli has no `UserDefaults` line.

**Task 0130 (the charts app's own `extension Array` method `average(of:)`).** No W08 golden line contains it:
`grep -n average apps/charts/scan.*` finds nothing.
- W08.1 scans each app as built by `xcodebuild`. There the index marks `average(of:)` as declared in the app's
  own module, and the scan leaves it out.
- The `+ {namespace: Swift.Array, english: "average(of:)"}` line comes from W09.0's scan, which builds its index
  stores with `swiftc -typecheck -index-store-path` (W09 checks report §5 F2).

So 0130's fix should leave the W08 goldens unchanged. If it touches scan code, W08.1's byte comparison will show it.

### 14.4 Runs (each twice)

```
goldens exit=0
== W08.1 run 1 start Mon Nov 30 14:31:45 PST 2026
== W08.1 run 1 exit=0 Mon Nov 30 14:35:59 PST 2026
== W08.2 run 1 start Mon Nov 30 14:35:59 PST 2026
== W08.2 run 1 exit=0 Mon Nov 30 14:36:12 PST 2026
== W08.3 run 1 start Mon Nov 30 14:36:12 PST 2026
== W08.3 run 1 exit=0 Mon Nov 30 14:37:31 PST 2026
== W08.4 run 1 start Mon Nov 30 14:37:31 PST 2026
== W08.4 run 1 exit=0 Mon Nov 30 14:58:47 PST 2026
== W08.1 run 2 start Mon Nov 30 14:58:47 PST 2026
== W08.1 run 2 exit=0 Mon Nov 30 15:02:07 PST 2026
== W08.2 run 2 start Mon Nov 30 15:02:07 PST 2026
== W08.2 run 2 exit=0 Mon Nov 30 15:02:21 PST 2026
== W08.3 run 2 start Mon Nov 30 15:02:21 PST 2026
== W08.3 run 2 exit=0 Mon Nov 30 15:03:53 PST 2026
== W08.4 run 2 start Mon Nov 30 15:03:53 PST 2026
== W08.4 run 2 exit=0 Mon Nov 30 15:14:14 PST 2026
```

Last line of each:

```
run 1 W08.1: gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
run 1 W08.2: W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
run 1 W08.3: gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2; index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed
run 1 W08.4: gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
run 2 W08.1: gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold
run 2 W08.2: W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched
run 2 W08.3: gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2; index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed
run 2 W08.4: gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place (15 files identical (830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces)) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written
```

All 8 exit 0, and the second run of each check passed against the same goldens, so the goldens are stable. W08.4 took 21 min and 10 min (load average 75–145, four other builders).

**On the expectation about `CGSize width`/`height`:** their rows did not change status. In swiftui they were and remain `covered … wrapped`, with 2 uses each. The CGFloat corrections change the wrappers' types (manifest `typeCorrections`), not whether the symbols are wrapped.

**Clean-up:** I deleted the workspace's `.build`. No `.build` or `.swiftpm` is left under `Tests/`, `scripts/` or `Spikes/`. There are no app copies left in scratch, and only small text files remain there. I rewrote `evidence/W08/checks-before-lock.sha256` over the 5 final scripts and the 55 final goldens.


VERDICT: DONE — final regeneration at c0c581bb from the final .mode-a: only manifest.yaml (typeCorrections) and the suggested/candidates copies changed (task 0106); all 15 scan outputs are unchanged; every W08 check passed twice; ready to lock
