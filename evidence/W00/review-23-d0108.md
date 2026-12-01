# Review 23: lock change D-0108, the W08 goldens under `Tests/Fixtures/W08/apps/`

Reviewer: reviewer-d0104 (independent; did not write the change). Date: 2026-12-01.

- Current: main checkout at `b448468`, clean working copy, 57 golden files.
- Proposed: 40 files under `…/tmp/lockchange-d0108/Tests/Fixtures/W08/apps/`. Fingerprint of the
  set as reviewed (`find . -type f | sort | xargs shasum -a 256 | shasum -a 256`, run in
  `lockchange-d0108/`): `097542a435fdd3dd73173bead1eac96c78c8ce5094795935c93f145a9befea8a`.
- Method: plain `diff` of current against proposed for all 40 files, every scan diff read in full;
  `cmp` of the configuration copies against the live files; `shasum` of `.mode-a`; the D-0102 diff
  reversed on scratch copies. No builds, no check runs: that W08.1, W08.2 and W08.3 pass against the
  proposed files I take from `verify-goldens.log` (three `PASS` lines), not from a run of mine.

One correction to the brief: 17 golden files are unchanged, not 15 (the five `config.yaml`, the
five `lexicon/canonical.yaml`, three `sources.sha256`, two `anchors.txt`, and the cli's
`scan.table.txt` and `scan.yaml`). 40 + 17 = 57; no file is added or removed.

## 1. Is every changed line explained? Yes. Nothing is changed that the three causes do not explain.

**Cause 1, configuration copies (25 files, the same five in each app).**

| file | lines | against the live file at the head |
|---|---|---|
| `selection.yaml` | +4, −0 | identical to `bibliotek/selection.yaml` in all five apps |
| `manifest.yaml` | +134, −17 | identical to `bibliotek/manifest.yaml` |
| `macros-and-selectors.yaml` | +18, −0 | identical to `bibliotek/macros-and-selectors.yaml` |
| `lexicon/suggested.yaml` | +68, −0 | identical to `lexicon/suggested.yaml` |
| `lexicon/candidates.yaml` | +92, −0 | identical to `lexicon/candidates.yaml` |

- The four selection items are `Foundation UserDefaults`, `UserDefaults.set(_:forKey:)` (sense
  `set: assign`), `UserDefaults.standard`, `SwiftUI.DismissAction callAsFunction()`.
- The manifest's 17 removed lines are 17 protocol entries (`Hashable`, `Sendable`, `Shape`, …);
  each comes back once, unchanged except for an added `parents:` field. No entry key is lost
  (830 entries become 865, 35 gained); the `unwrapped` section is the same 24 lines; the sections
  `unwrappedOverloads` and `incompleteFamilies` are new.
- `macros-and-selectors.yaml` gains the sections `attributes`, `builtin-labels`, `tuple-labels`,
  `implicit-names` and a comment; nothing removed.
- `lexicon/canonical.yaml` is not in the proposal; the five current copies and the live file all
  have SHA-256 `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`. The five
  `config.yaml` copies also still equal `bibliotek/config.yaml`.

**Cause 2, scan outputs (13 files).** Every changed row is one of the four newly selected symbols,
or a summary line that follows from them.

| app | `scan.table.txt` / `scan.yaml` | summary | `scan.diff` |
|---|---|---|---|
| cli | unchanged (it uses none of the four) | 148 symbols, 147 covered, 1 untranslated (unchanged) | 4 new `-` lines: the four items, selected and not used |
| swiftui | 3 `UserDefaults` rows and `DismissAction.callAsFunction()` (2 uses): `untranslated … not-selected` becomes `covered … wrapped` | 266/5 becomes 270/1; Foundation 16/3 to 19/0; SwiftUI 216/2 to 217/1 | 4 `+` lines gone |
| charts | 3 `UserDefaults` rows | 262/5 becomes 265/2; Foundation 27/3 to 30/0 | 3 `+` lines gone, 1 new `-` (`callAsFunction()`, not used) |
| swiftdata | 3 `UserDefaults` rows and `callAsFunction()` (3 uses) | 207/6 becomes 211/2; Foundation 24/3 to 27/0; SwiftUI 117/2 to 118/1 | 4 `+` lines gone |
| viewer | 3 `UserDefaults` rows | 239/5 becomes 242/2; Foundation 39/4 to 42/1 | 3 `+` lines gone, 1 new `-` |

- The symbol totals do not move in any app; every count moves towards covered; no row disappears
  (each table and yaml has the same number of lines before and after); no symbol becomes
  untranslated.
- The changed line numbers are exactly those predicted in `evidence/W08/checks-fix-report.md`
  §14.3 (for example swiftui table 11, 24, 25 and heading 6; charts yaml 72, 97, 98 and heading 68;
  viewer diff 124, 219, 220). §14.3 predicted only the `UserDefaults` lines; the
  `DismissAction` lines are the fourth selection item and behave the same way.
- `set(_:forKey:)` and `standard` read `wrapped; fallback: override`, as the other members of
  classes already do (e.g. `FileManager.default`; 34 such rows in the viewer's current table). The
  yaml line for `set` gains `senses: {set: assign}`, as in the selection.
- Use counts agree with the sources: one `UserDefaults` line in each of the four GUI apps' `App`
  file and none in the cli; `dismiss()` twice in the swiftui app, three times in swiftdata, never
  in charts or viewer.
- `scan.diff` has no context lines, so a symbol that is both used and selected has no line: a
  `+` line going away without a replacement is the expected form.

What stays untranslated after the change, all unchanged rows: `print` (variadic) in cli and
swiftdata, `SwiftUI.App init()` in the four GUI apps, `? sin(_:)` in charts,
`Foundation.NSRange init(_:in:)` in viewer.

**Cause 3, `sources.sha256` of cli and viewer (2 files).** See §2.

## 2. Do the two `sources.sha256` changes match exactly the edited files? Yes.

- Each file changes in one line: cli `Sources/TextTool.swift` (`b1782402…` to `488b6b38…`), viewer
  `Harness/main.swift` (`ba0ee073…` to `8644d3e9…`).
- `shasum -a 256 -c` in `.mode-a/<app>` against the lists as they would be after the change: cli
  7 of 7 OK, swiftui 8 of 8, charts 8 of 8, swiftdata 10 of 10, viewer 11 of 11. Against the
  current lists, cli and viewer each fail on exactly that one file.
- Reversing `evidence/W09/examples-skeleton-mode-a.diff` on scratch copies of today's two files
  gives exactly the old hashes (`b1782402…`, `ba0ee073…`). So the D-0102 edits are the whole
  difference: `commandName: "texttool"` to `"טעקסט־געצײַג"`, and `/(` to `\u{2F}(` on three lines
  (four occurrences) of the harness. `run-transcript.sh` is not in the list, before or after.

## 3. Does anything get weaker? No.

- The same 57 files are compared; none is dropped, none emptied.
- Tables and yaml pin the same number of rows; the hash lists the same number of files.
- The scan diffs pin 4 more `-` lines in cli, and in the GUI apps the `+` lines that go are
  replaced by `covered` rows in the table and yaml, which are pinned.
- The configuration copies remain byte-for-byte copies of the live files, which is what they pin.

## 4. Spot check against `evidence/W09/<app>/SYMBOLS.md`

- swiftui, line 69: "`DismissAction.callAsFunction()` (called as `dismiss()`)"; the table now has
  it covered with 2 uses.
- swiftdata, line 28: "`dismiss` (`DismissAction`, `callAsFunction`)"; covered, 3 uses.
- charts and viewer do not list `dismiss`; their tables have no such row, and their `scan.diff`
  gains the `-` line.
- `UserDefaults` is in none of the five `SYMBOLS.md` files, though four apps use it (the
  right-to-left line added to each `App` file). That is a gap in those notes, not in the goldens.

Scratch: nothing left.

VERDICT: APPLY
