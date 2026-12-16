# W10 test plan: the code viewer's features

Written by the W10 tests-first lane on 2026-12-16, before any W10 implementation, at `9060f759`
(143 of 167 checks, 86 %). Sources: `gikh-handover.md` (W10, Tests, GUI checks, failures that look
spurious), `gikh-design_5.md` ("Example applications", "Bidi marking"), `docs/w09-test-plan.md`
(§2, Q15–Q18, E1–E4, "What W09's layout must not block"), `docs/mode-b-lexer.md` §3–§5,
QUESTIONS.md I6 and I7, DECISIONS.md D-0089, D-0095, D-0164, D-0166, D-0168, the viewer as
committed (`Examples/viewer/`) and its English original (`.mode-a/viewer/`, read only).

Line numbers below are those of `Examples/viewer/Sources/*.gikh`; A↔B keeps lines, so they are
also the original's.

---

## 1. Survey: what the viewer does today

The app was not launched in this lane. Every feature W10 asks for is written; none has been seen
working in Yiddish yet (W09e.8 and W09e.9 have never run: the screen was locked). What could be
tested without a screen was tested, with the scripts of §2, against this workspace's own build.

| Check | State | Where | What was found |
|---|---|---|---|
| **W10.1** open a `.gikh` file from the open dialog and with `open -a` | **present, unproven** | `CodeViewerApp.gikh:12` (`DocumentGroup(viewing:)`), `SourceDocument.gikh:7` (exported `org.gikh.source`), `:12` (`readableContentTypes`), `:20` (`init(configuration:)`); `project.yml:52` (`CFBundleDocumentTypes`, role Viewer, rank Owner), `:58` (`UTExportedTypeDeclarations`, extension `gikh`) | The probe's `document` section passes: the type is `org.gikh.source`, conforms to `public.source-code`, the document keeps its text scalar for scalar. The plist test passes on `Support/Info.plist` and on a built `.app`. `DocumentGroup(viewing:)` with no document shows the system Open panel (W09 Q18), which no check may read or drive (I6, I7): see §2.2 W10.1 |
| **W10.2** RTL: right-aligned, markers invisible, indentation from the right | **present, verified without a screen** | `SourceTextView.gikh:23–24` (the text view's base direction and alignment), `:66–69` (every paragraph right to left, right-aligned), `:61` (markers `.clear`); `CodeViewerApp.gikh:8` (`AppleTextDirection`, D-0089) | Laid out with TextKit in a 700-point container, every one of the 25 non-blank lines of the fmt sample `מאָדעל/״ליסטע.gikh` starts at the right edge minus its indentation (4 levels, within 1.5 points), and no marker takes any width; the same text laid out left to right fails the same measurement. The sample is in fmt form and `gikh verify` passes |
| **W10.3** distinct colours for keywords, names, strings, comments | **partial** | `SyntaxHighlighter.gikh` (`tokens(in:)`, pure, standard library only), `KeywordList.gikh:15`, `:24` (the bundled `Keywords.txt`), `SourceTextView.gikh:52–63` (one colour per class), `:77–83` (attributes per token) | (1) The 31 hand-written classification cases (§2.3) all agree with the Yiddish highlighter, and it covers all 14 `.gikh` files of the app exactly. (2) Every token is drawn in its class's colour. (3) **Keywords (`systemPink`) and strings (`systemRed`) are ΔE 15.4 (light) and 16.5 (dark) apart** in CIELAB; every other required pair is at least 66 apart. On a screen they read as two reds, told apart mainly by the keywords' bold weight. (4) **`Harness/main.gikh` does not build in Yiddish**: `gikh compile` gives 8 errors, all library gaps (§3.4). W09 claimed it would (E3, Q15) |
| **W10.4** file-tree sidebar; selecting a file opens it | **present, with a gap in reaching the project's folders** | `FileTree.gikh:22` (folders, then `.gikh` files, Finder order, hidden items and empty folders left out, 8 levels), `DocumentWindow.gikh:43–65` (`List(_:children:selection:)`, `.onChange` opens the selection), `:22`, `:33` ("עפֿענען אַ פּאַפּקע", `fileImporter`), `Workspace.gikh:52`, `:61`, `:67`, `:74` | The model passes the probe (a made tree and the sample; selection opens a file in the focused pane, a folder opens nothing, an unreadable file shows a failure). **Gap:** the sidebar's root is the opened document's folder (`Workspace.gikh:52`). Every check launches the viewer with `מאָדעל/״ליסטע.gikh` (W09 Q18, `lib.sh viewer_document`), so the sidebar shows only `מאָדעל`'s two files, never the project's folders; the only other way in is "עפֿענען אַ פּאַפּקע", a system panel no check may drive. W09e.9's row 4 (`click-row בליק`, `screens.tsv`) cannot succeed. W10.4 therefore launches with the sample's top-level file `״ליסטע־אַפּ.gikh` (Q-B) |
| **W10.5** two or more files tiled in one window | **present, verified without a screen (model)** | `PaneViews.gikh:8` (`HSplitView` over the panes), `DocumentWindow.gikh:26` ("צולײגן אַ שויב"), `Workspace.gikh:31` (at most 4), `:86` (`addPane`), `:95` (`closePane`) | The probe: adding a pane focuses it, selecting a file fills the focused pane only (two different files side by side), four at most, the last pane cannot be closed. Whether `HSplitView` lays them side by side is only visible on a screen |
| **W10.6** every W09e check still passes | **open** | — | PROGRESS.md: W09e.8 and W09e.9 open (screen); the rest pass |

In five lines: W10.1 written, the open dialog unprovable without the user; W10.2 written and
measured right; W10.3 written, two colours too close and the harness not building in Yiddish;
W10.4 written, but no launch the checks may use shows the project's folders; W10.5 written and
right in the model; nothing yet seen on a screen in Yiddish.

---

## 2. The checks

### 2.0 Ground rules (W09's, unchanged)

1. One script per id, `scripts/checks/W10.<n>.sh`, a thin wrapper around the shared helper
   `scripts/examples/check-w10.sh <n>`, which sources `lib.sh` (`w09_init viewer`, `CHECK_ID=W10.<n>`).
2. **No screen first.** Each of W10.1–W10.5 runs everything that needs no screen, printing one
   `PASS:`/`FAIL:` line per assertion, and only then its screen part. Without `GIKH_GUI_LOCK` it ends
   with lib.sh's house line `NOT RUN: W10.<n> is a GUI check; set GIKH_GUI_LOCK …` and fails. So a
   full `check.sh` run never touches the screen, and a failure that needs no screen is reported
   before the NOT RUN.
3. The screen part follows lib.sh: the build (`build.sh viewer mode-b`, shared with W09e.7) before
   the lock; `gui_session_check` (locked screen, asleep display, Screen Recording); `gui_lock`;
   `ui_helper` (Accessibility); the app launched with a copy of the samples outside `~/Documents`
   and outside the tree (`viewer_document`); only processes the check started are stopped.
4. **Only the app's own window.** Screenshots are `ui shot` (exactly the app's standard window;
   it refuses when a dialog, panel or sheet is up). The new reader `scripts/examples/ui/w10ax.swift`
   reads only the app's single standard window (refusing, NOT RUN, when there is another window or
   a sheet), sends no event, takes no picture, and never reads a text area's contents.
5. Evidence to `GIKH_EVIDENCE_OUT/W10/` (outside the tree); the orchestrator looks at every PNG and
   copies the files into `evidence/W10/`. Screenshots: `screens/01a-open-a.png`,
   `01b-open-dialog.png`, `02-rtl.png`, `03-highlighting.png`, `04-file-tree.png`, `05-tiling.png`.
6. Starting values that only a screen can settle (the click steps, the `key right` that expands a
   folder, the roles `w10ax` reads, the pixel tolerance and count) are tuned by the checks' author
   at the first GUI run, before the lock, as `screens.tsv`'s coordinates were (D-0095).

### 2.1 Where the testable logic lives, and the language of the tests

The viewer is an app target written in Yiddish; its logic is not a library a Swift test target can
import, and W09's rule 6 keeps locked Swift tests away from `Examples/`. So the W10 tests are
**programs built with `gikh compile` from the committed `.gikh` files plus one test file**, run by
the check scripts (the pattern W09 planned for the harness, P14):

- **The model probe** `Tests/Fixtures/W10/probe/main.swift` is built with every
  `Examples/viewer/Sources/*.gikh` except the `@main` file, the probe passed to swiftc after `--`.
  It is written in **Mode C**: framework names in English, the app's names as the `.gikh` files spell
  them (`״אַרבעטפּלאַץ`, `״מקור־סטיל.אַטריבוטירט־טעקסט(פֿאַר:אױסהײבער:)`). Reason: it reads AppKit
  state the app never reads (`NSLayoutManager`, attributes of an `NSAttributedString`), and
  ביבליאָטעק wraps only what the apps use. Converting it from Mode A would need library symbols
  selected only for a test.
- **The classification driver** `Tests/Fixtures/W10/highlighter/main.swift` is written in **Mode A
  English**, calls only the app's own API and what the app already uses, and is converted by
  `gikh to-yiddish` (the viewer's project dictionary, module `GikhViewer`) at check time, then built
  with `SyntaxHighlighter.gikh` and `KeywordList.gikh`. A Yiddish rename of the app's names does not
  touch it.
- The logic that lends itself (the highlighter, the keyword list, the file-tree model, the
  workspace's panes, the style) **already lives in UI-free files** or in pure functions of
  `SourceTextView.gikh`'s `SourceStyle`. No move is needed; the implementer should keep it that way
  (no SwiftUI view state in `Workspace`, `FileTree`, `SyntaxHighlighter`).

Python (stdlib only, `-I`) does the comparisons: `w10_highlight.py` (cases, goldens, coverage),
`w10_pixels.py` (colour distance, screenshot pixels).

### 2.2 Per check

**W10.1 — opens a `.gikh` file from the open dialog and with `open -a`.**
- No screen: probe `document` (the type `org.gikh.source`, conforming to `public.source-code`; the
  document reads exactly it; text kept scalar for scalar, markers included). The built `.app`'s
  `Info.plist` has a `CFBundleDocumentTypes` entry for `org.gikh.source` with role Viewer (or
  Editor) and exports `org.gikh.source` with extension `gikh`.
- Screen (a): `open -a <app> <copy of מאָדעל/״ליסטע.gikh>`, literally; refused (NOT RUN) if the viewer
  is already running, since `open -a` would hand it the file. `ui window`, `ui has-window ״ליסטע`,
  `01a-open-a.png`.
- Screen (b), **the open dialog, assisted**: without `GIKH_W10_ASSISTED=1` the check ends NOT RUN
  after (a). With it, the app is launched with no document (`DocumentGroup` shows the Open panel);
  the check prints the path of the copied `״זאַך.gikh`, the user chooses it in the panel and presses
  Return in the terminal; then `ui window` (refuses while any panel is up), `ui has-window ״זאַך`,
  `01b-open-dialog.png`. **How it is evidenced without capturing a system panel:** the app was
  launched with no document, so the only way a window titled `״זאַך` can appear is through the
  panel; the log records the launch and the user's confirmation; the screenshot shows only the
  app's window after the panel closed. The check never reads, drives or captures the panel (I6,
  I7).
- Evidence: `probe-document.txt`, `screens-W10.1.log`, the two PNGs.

**W10.2 — RTL rendering of a `fmt`-formatted sample.**
- No screen: `gikh fmt` on a copy of `מאָדעל/״ליסטע.gikh` changes no byte, and `gikh verify` passes.
  Probe `layout`: every paragraph right to left and right-aligned; every marker transparent; with
  TextKit in a 700-point container, every non-blank line's first character (after RLM, indentation
  and markers) ends at the right edge minus its indentation × the width of a space (±1.5 points),
  with at least 10 lines at 3 or more levels; no marker glyph has width; **negative control:** the
  same text with a left-to-right paragraph style must fail the measurement.
- Screen: launched with the sample, one pane (`w10ax panes`), `02-rtl.png`.

**W10.3 — syntax highlighting, and a locked test of the classification.**
- No screen, in order: (1) the locked classification test (§2.3), with its negative control (one
  class changed in a copy of `expected.txt` must fail); (2) `Harness/main.gikh` built with
  `gikh compile` and run on `Keywords.txt` and the samples, exit 0 (W09 E3, Q15); (3) probe
  `colours`: keyword, name (and type name), string and comment colours pairwise different, none the
  text colour or clear, markers clear, every token of `״זאַך.gikh` drawn in its class's colour on
  every UTF-16 unit, and each of the four classes present; (4) `w10_pixels.py distinct`: in both
  appearances every required pair is at least **ΔE 20** apart (CIE76; `!=` between two `NSColor`s
  would accept two near-identical reds); (5) the built `.app` bundles `Keywords.txt` equal to
  `Examples/viewer/Resources/Keywords.txt`.
- Screen: launched with `״ליסטע.gikh`, `click-row ״זאַך.gikh`, the window shows that title,
  `03-highlighting.png`; `w10_pixels.py shot`: converted to sRGB with `sips`, each pixel given to the
  nearest class colour within ±28 per channel, and keywords, names, strings and comments each have at
  least 30 pixels in one appearance. Tried on the English original's screenshot
  (`evidence/W09/viewer/mode-a-main.png`, a file without strings): keywords, names and comments are
  found and strings correctly are not.

**W10.4 — the file-tree sidebar.**
- No screen: probe `tree` on a tree the probe makes (folders before files, Finder order `9` before
  `10`, hidden files and folders, non-`.gikh` files and folders without `.gikh` files left out,
  level 7 shown and level 8 not, files without children) and on the sample (what the sidebar shows
  equals the disk). Probe `workspace` (selection opens a file in the focused pane; a folder opens
  nothing; a failure shows in the pane).
- Screen: launched with the sample's top-level `.gikh` (`״ליסטע־אַפּ.gikh`, so the sidebar's root is
  the project); the window's texts include the first folder holding `.gikh` files (`בליק`) and the
  top-level file; `click-row בליק`, `key right`, `click-row` its first file; the texts include it;
  `04-file-tree.png`.

**W10.5 — two or more files tiled in one window.**
- No screen: probe `workspace` (the panes part).
- Screen: launched with `״ליסטע.gikh`; `click-button צולײגן אַ שויב`; `click-row ״זאַך.gikh`;
  `w10ax panes` gives two or more text areas whose frames are side by side (x ranges disjoint within
  2 points, vertical overlap at least 80 %, each at least 150 points wide); the texts include both
  file names; `05-tiling.png`.

**W10.6 — every W09e check still passes.** Runs `scripts/checks/W09e.1.sh` … `W09e.12.sh`, each
as its own process from the root, and fails on any failure (the reason of the first in the last
line). It requires all twelve to exist. W09e.8 and .9 need the screen, so W10.6 passes only in a
GUI-queue run. Cost: it reruns W09e's builds (incremental) and the SIL comparison.

### 2.3 Locked tests (written before the code, by this lane)

| File | What it locks |
|---|---|
| `Tests/Fixtures/W10/highlighter/cases.txt` | 31 cases, each a Mode B fragment with placeholders: `«RLM»` `«LRI»` `«RLI»` `«FSI»` `«PDI»` `«LF»` `«CR»` `«TAB»`, and `«kw:<English>»` for a keyword's Yiddish spelling, taken from the compiled keyword table and required to be in `Keywords.txt`, so a respelled keyword does not break the test. They cover the fmt line and the design doc's example line, keywords against names and type names (״ and Latin capitals), `Self`/`self`, English keyword spellings (not keywords), line, doc, nested and unterminated block comments (markers inside them are comment), strings with interpolations (nested parentheses, a string inside), escapes, raw strings (`/(` text, `/#(` interpolation), multi-line and unterminated strings, CR LF, numbers (fractions, hex, exponents, `_`, binary, tuple indices), operators (dot operators, `?.`), Mode B's slashes (`\` division, `/` key path), `#` keywords and `#` before a name, extended regex literals on one and several lines, backticked and `$` names, words that only begin with a keyword, keywords inside an interpolation, an attribute, a closing-brace line, a marker inside a string, and blank text |
| `Tests/Fixtures/W10/highlighter/expected.txt` | For each case, the **runs**: maximal stretches of one class, broken by whitespace, as `<class> ⟦<text>⟧`. Runs, not tokens, so the golden fixes what is coloured how, not how the highlighter cuts its tokens. Written by hand from `docs/mode-b-lexer.md` §3–§5 and the highlighter's eight classes before it was run; the first run agreed on all 31 |
| `Tests/Fixtures/W10/highlighter/main.swift` | The driver (§2.1). Its `switch` names the eight classes: a ninth class added by the app is a reviewed change of this file |
| `Tests/Fixtures/W10/probe/main.swift` | The model probe, sections `document`, `layout`, `colours`, `tree`, `workspace` (§2.2) |

Beyond the cases, `w10_highlight.py compare` holds the highlighter to these invariants on every
`.gikh` file of the app (`Sources/`, `Harness/`, `Samples/`): tokens in order, not overlapping, not
empty, nothing but whitespace and line ends left uncovered, every line-start RLM a marker token of
its own, and keywords, names, strings and comments all present.

### 2.4 First real runs (this lane, 2026-12-16, this workspace's own `swift build`)

| Check | Result | Last line |
|---|---|---|
| W10.1 | **not run here** | it builds the viewer's `.app` in this workspace; the volume had 12 GB free, and a fresh viewer build would take it under the 10 GB that `check_disk` requires of every lane. The plist test was run on `Support/Info.plist` and on a built `.app`: PASS |
| W10.2 | FAIL (NOT RUN) | 9 PASS lines, then `NOT RUN: W10.2 is a GUI check; set GIKH_GUI_LOCK …` |
| W10.3 | FAIL | 31/31 cases and 14/14 files pass, negative control passes; then `W10.3: Examples/viewer/Harness/main.gikh does not build with gikh compile (8 errors; first: type '״באַפֿעל־ליניע' (aka 'CommandLine') has no member 'אַרגומענטן')`. Run with the harness step skipped (earlier draft): `W10.3: colours too close to tell apart at a glance (ΔE below 20): dark keyword/string ΔE 16.5; light keyword/string ΔE 15.4` |
| W10.4 | FAIL (NOT RUN) | 20 PASS lines, then NOT RUN |
| W10.5 | FAIL (NOT RUN) | 16 PASS lines, then NOT RUN |
| W10.6 | **not run here** | it reruns W09e.7's xcodebuild and the SIL builds (disk, as W10.1) |

The screen-free parts of W10.2, .4, .5 pass because the logic was already written in W09: the
tests were written to the design and the handover, not to the code, and the code meets them. What
remains is evidence on a screen, the two W10.3 defects, and W10.4's launch.

### 2.5 What a wrong implementation could still pass (for the reviewer)

- **The pixel test** counts colours, not places: a legend of coloured squares would pass it. The
  reviewer looks at `03-highlighting.png`; the probe's per-token check is the real proof.
- **The layout probe** measures the attributed string the app builds, laid out by TextKit in a
  container, not the app's `NSTextView` (its `textContainerInset`, the scroll view). The screenshot
  covers the rest.
- **W10.1 (b)** relies on the user's confirmation that the file came through the panel; the log
  shows the no-document launch.
- **The Mode C probe** compiles against the names the app has today; it cannot detect a feature that
  moved into new code the probe does not call. The screenshots must show the features.

---

## 3. The cost on earlier waypoints

### 3.1 What pins the viewer's original

Any edit of `.mode-a/viewer/` (Sources, Harness, Support, Resources) changes all of these:

| Pinned by | File | What changes |
|---|---|---|
| W08.1 | `Tests/Fixtures/W08/apps/viewer/sources.sha256`, `scan.table.txt`, `scan.yaml`, `scan.diff` (made by `scripts/w08-goldens.sh`) | checksums of Sources/, Harness/, Support/; the symbol scan, if a symbol is added or dropped. Locked: a lock change (DECISIONS.md entry, separate manifest commit, review) |
| W09e.3 | `Examples/viewer/mode-a.sha256`, every `Examples/viewer/Sources/*.gikh` and `Harness/main.gikh` | regenerated by `gikh to-yiddish` + `gikh fmt` (§1.4 of the W09 plan, Q22) |
| W09e.2 | `evidence/W09/viewer/mode-a-sources.sha256`, `mode-a-build.log`, `mode-a-build-tail.log`, `mode-a-launch.log`, `mode-a-main.png`, `mode-a/*` | redone: build and relaunch the original (`GIKH_REBUILD=1`, GUI), screenshot looked at, the D-0166 route |
| W09e.1 | `Examples/viewer/CHECKLIST.md` | line numbers, if lines move |
| W09e.11 | `scripts/examples/known-differences/viewer.txt` (8 lines, D-0168, locked) | entries whose lines move are stale; a reviewed lock change |
| W09e.10 | PROGRESS.md's fallbacks table, viewer row | if a new symbol falls back |
| W09e.5 / W09.0 | `bibliotek/selection.yaml`, the lexicon | a newly used symbol must be selected (W09.0's `scan --format diff` has no `+` line) and have words; words missing from the lexicon go to the translator as **candidates**; only the user moves a word into `canonical.yaml` |
| W09e.6 | `Examples/viewer/Resources/Keywords.txt` | only if the lexicon's keywords change |
| W09e.9 | `Examples/viewer/SCREENS.md`, `screens.tsv` | row 4 cannot work as written (§1); not locked |

### 3.2 What W10 is likely to change in the original

| Change | Needed for | Symbols | In the selection? |
|---|---|---|---|
| A string (or keyword) colour at least ΔE 20 from every other required class | W10.3 | one of `NSColor.systemBrown`, `systemBlue`, `systemIndigo`, `systemYellow`, `systemMint`, `systemCyan` | **none is selected**; each needs the selection line and its word |
| Nothing else is known to be needed; the first GUI run may show more (window size, mirrored toolbar, the split view's direction) | W10.1–W10.5 | unknown | — |
| Optional (Q-B, not recommended): find the project root above the opened document | W10.4 | `FileManager.fileExists(atPath:)` (selected), `URL.deletingLastPathComponent()` (selected) | yes |

### 3.3 Proposal: change the original once, at the end of W10

1. First run every W10 check's screen part (task 0224) and collect every defect it shows.
2. Then make **all** edits of the original in one change (task 0223): the colour, and whatever 0224
   found. Build and launch the original in English (W09 process step 1).
3. Convert once (`to-yiddish`, `fmt`), and in the same change renew everything in §3.1: W08.1's
   goldens with `scripts/w08-goldens.sh`, `mode-a.sha256`, W09e.2's evidence, CHECKLIST lines,
   the known-differences list (re-reviewed), the fallbacks row, the selection and suggested words.
   The locked files go through one lock change (one DECISIONS.md entry, one manifest commit, one
   review), as D-0166 and D-0168 did.
4. Then run W10.1–W10.6 and W09e.1–W09e.12 on that head.

Edits per feature would repeat step 3 for each; it is the expensive part (a lock change, a review,
a GUI relaunch of the original).

### 3.4 The harness's library gaps (no change of the original)

`gikh compile` of `SyntaxHighlighter.gikh`, `KeywordList.gikh`, `Harness/main.gikh` gives 8 errors.
`Examples/viewer/SYMBOLS.md` lists the harness's symbols as "not converted"; none of these is in
`bibliotek/selection.yaml`: `CommandLine.arguments` (the type is selected, the member is not),
`exit(_:)`, `String(contentsOfFile:encoding:)`, `String(format:_:)`,
`FileManager.enumerator(at:includingPropertiesForKeys:)`, `FileManager.DirectoryEnumerator.allObjects`,
`zip(_:_:)`, `Sequence.allSatisfy(_:)`, `Range.lowerBound`, `Range.upperBound`. And one wrapper
defect: `String`'s subscript by `Range<String.Index>` resolves to the wrapped `Int` subscript
(`subscript 'אינדעקסירונג(_:)' requires the types '״שטריקל.״אינדעקס' and 'Int' be equivalent`). Adding
them is selection, words and regeneration (W07.1 and W07.5 read the selection; the usual route of
tasks 0158 and 0221). Words missing from the lexicon are candidates for the user.

---

## 4. Tasks

| Task | Turns green | Lane | Depends on | Parallel with |
|---|---|---|---|---|
| **0222** The harness's library symbols and the `String` range subscript | W10.3's harness step | library writer (one writer of the selection and the generator) + translator for words | — | 0224 |
| **0224** First GUI run of W10.1–W10.5 (and W09e.8, W09e.9), tuning, W09e.9 row 4 | the screen parts of W10.1, .2, .4, .5; W09e.8, W09e.9 | orchestrator (GUI queue), the user for W10.1 (b); the W10 files are locked at its end | — | 0222 |
| **0223** The original's W10 edits, all at once, and the one re-pin | W10.3's colour distance and pixel test | app integrator | 0224 (its findings), 0222 | — |
| **0225** Final run, evidence and review | W10.6, and W10 as a whole | orchestrator + independent reviewer | 0222, 0223, 0224 | — |

Four tasks; 0222 and 0224 run in parallel, then 0223, then 0225.

---

## 5. Questions the design leaves open (recommended answers)

| # | Question | Recommended | Why |
|---|---|---|---|
| Q-A | How is "from the open dialog" evidenced, when no check may read, drive or capture a system file panel (I6, I7)? | **Assisted run**: the user at the screen picks the file, presses Return; the check proves the rest (§2.2 W10.1) | Honest and cheap: one minute of the user's time, once. Alternatives: the user's own screenshot of the window (weaker: nothing proves the panel was used); approving a helper that types into the panel (I7 was refused once) |
| Q-B | W10.4: how do the checks reach the project's folders? | **Launch with the sample's top-level file** (no app change), and fix W09e.9's row 4 to steps that work from `מאָדעל` | The design asks that the sidebar "shows a sample project's folders and files": it does whenever the opened file sits at the project root. Finding a root above it is new behaviour the design does not ask for, and costs a re-pin |
| Q-C | Is "distinct colours" satisfied by keyword pink against string red (ΔE ≈ 16)? | **No: require ΔE ≥ 20** between the four required classes, and change one colour in 0223 | They read as two reds; bold is not a colour. 20 is a common "different at a glance" threshold |
| Q-D | May the probe be written in Mode C, naming the app's Yiddish names? | **Yes** | The alternative selects AppKit symbols into ביבליאָטעק only for a test, against the design's scope rule. A rename of the app's API breaks the probe loudly; that is a reviewed lock change, like any locked test |
| Q-E | Should W10.3 also build and run the app's own harness? | **Yes** (as scripted) | W09 E3 and Q15 promised it; the examples must build; it exposes 0222's gaps |
| Q-F | W10.6 reruns twelve W09e checks; acceptable? | **Yes** | Independence of checks (D-0011); builds are incremental |

---

## Handover

Everything above is committed: scripts (one commit), Tests (one commit), this plan and the task
files. Nothing is locked: the orchestrator locks the W10 files after the first GUI run (0224), as
D-0095 did for W09. Scratch was under the job's tmp directory and is deleted.
