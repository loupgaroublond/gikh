# Review of two proposed GUI lock changes (0224 tuning, 0234 hover)

Independent reviewer (Opus 5.5), 2026-12-16, one round. Wrote none of the patches. Workspace `.worktrees/t0224`
at `43d87c71`. Patches: A = `evidence/W10/0224-proposed-lock-change/0224-tuning.patch`,
B = `evidence/W09/0234-proposed-lock-change/0234-hover.patch`.

Written after the reading part (sections 1 to 3, committed first), then extended with the screen part (section 4)
and the verdicts (section 6).

## 1. Applying, and what existing steps do differently

**Applying.** In a scratch copy of the five files (`git init`, `git apply`): A then B applies, B then A applies, and
the two results are byte-identical. The two `ui.swift` hunks are far apart (line 281 vs. lines 20 and 428).

**B changes no existing step.** It adds a `case "hover"` before `default:` and a key in `VERBS`; no line an
existing step runs is touched. An old `screens.tsv` validates and runs as before.

**A, `AXHeading` in `rowRoles`** (`click-row`, `right-click-row`). `find` is a depth-first search that returns the
first element in tree order whose role is in `rowRoles` and whose title, value, description or help *contains*
the text. Adding a role can change the result only where an `AXHeading` containing the text comes before, in
tree order, the element that matched before. From the sources (Mode A text in `.mode-a/`):
- viewer: the folder rows of `List(_:children:)` are the headings (A's own finding). The click-row texts are file
  names (`״זאַך.gikh`, `״ליסטע.gikh`, `״הױפּט־בליק.gikh`) and the folder `בליק` (W10.4, which failed before
  A: nothing matched). The pane header shows the file name as a plain `Text` (static text, matched before A
  already). Possible headings: `ContentUnavailableView` titles (`קײן טעקע`, `קײן פּאַפּקע`,
  `מע קען ניט עפֿענען די טעקע`), none containing a click-row text.
- swiftui: `Section("רעצעפּטן")`, `Section("געצײַג")` headers in the sidebar; click-row texts
  `פּאָמידאָרן־זופּ`, `האָניק־לעקעך`, `טעלער־סטודיע` are not contained in either. Detail views use
  `SectionCard(title: "אינגרעדיענטן" / "טריט")`, also not.
- charts, swiftdata: no `Section` header text equals or contains a click-row text by the sources; the
  charts click-row texts are sidebar screen names (`פֿאַרגלײַך`, `באַדינגען`, `היץ־מאַפּע`, `פֿאָרשער`,
  `טענדענצן`), which are also each screen's `navigationTitle` (the window/toolbar title, read as static text
  before A already, if at all).
- check-w10.sh: `click-row "$(basename "$OTHER")"` (W10.3, W10.5), `click-row "$FOLDER"` and
  `click-row "$(basename "$INNER")"` (W10.4).
Reading cannot settle which elements SwiftUI exposes as `AXHeading` (A found that a folder row is one, which no
reading would have predicted). So this is checked on the screen: every `AXHeading` with its texts is listed at
every click-row of the four apps' steps and of W10.3–W10.5, and the first match is computed with and without
`AXHeading` (section 4).

**A, `AXHeading` in `w10ax texts`.** The listing feeds only `texts_hold` (W10.3, W10.4, W10.5; W10.1 and W10.2
use `has-window` and `panes`). `texts_hold` is `grep -F`: a substring anywhere in the listing satisfies it.
- W10.3 `texts_hold ״זאַך.gikh` after selecting it: meant to show the file is shown. The sidebar row of
  `״זאַך.gikh` is a static text whenever `מאָדעל` is expanded, so this assertion was already satisfied by the
  sidebar alone before A (pre-existing weakness, not A's; follow-up F3). A heading would add nothing unless a
  heading contains the file name.
- W10.4 `texts_hold בליק ״ליסטע־אַפּ.gikh`: means "the sidebar lists the first folder and the top-level file".
  The heading *is* the folder row, so A makes the assertion able to see what it means to see. Caveat (pre-existing,
  substring): `בליק` is also a substring of `״הױפּט־בליק.gikh`; that file is only listed once `בליק` is expanded,
  i.e. after this assertion, so it cannot satisfy it here.
- W10.4 `texts_hold ״הױפּט־בליק.gikh` after the click: means "the file is selected and shown". Satisfied by
  the sidebar row (visible once expanded) or the pane header; a heading could satisfy it only if a heading held a
  file name (checked on screen). Like W10.3, it does not by itself prove the pane shows the file (F3); the
  screenshot does.
- W10.5 `texts_hold ״ליסטע.gikh ״זאַך.gikh`: meant "each pane titled with its own file". Both names are in
  the sidebar whenever `מאָדעל` is expanded, before A as after (F3).
None of these becomes satisfiable by a heading where it was not before, unless a heading holds a file name; the
screen listing below settles that.

## 2. The fixed point `click-at 881,68` (W10.4)

- What sets the window: nothing in the check. `start_app` is `open -n -a <app> <doc>`; the window's frame comes
  from SwiftUI's `DocumentGroup` default (content `minWidth: 720, minHeight: 420`, no `defaultSize`) and from any
  frame macOS saved for the app (window restoration / autosave). The check neither sets nor checks it.
- The coordinate is window-relative (`windowPoint` adds the window's origin), so moving the window is harmless;
  resizing is not: the sidebar is on the right (RTL), so the chevron's x is `window width - 19` or so. At another
  width the click lands elsewhere.
- Could the check then pass wrongly? The next step is `click-row ״הױפּט־בליק.gikh`, which must find that file's
  row; an outline's collapsed children have no rows. A click elsewhere either does nothing, selects something, or
  hits another chevron (another folder, expanding it). In none of those does `״הױפּט־בליק.gikh` get a row unless
  `בליק` itself expanded; so the check FAILS (good), or passes only when the folder really expanded. Negative
  control in section 4: the click moved off the chevron must make W10.4 fail.
- A more robust form without a new tool feature: tried on the screen (section 4).

## 3. `hover` (B)

- Same coordinate handling as `click-at`: `windowPoint` (window-relative), `requireFrontmost(activating: true)`,
  `checkedWindow()`, then every point of the 6-point approach checked with `requirePoint` before any event, and
  `post` re-checks frontmost and point per event. Posts `mouseMoved` at `cghidEventTap`, so the real pointer moves.
  Waits 0.5 s; `run_screens` then sleeps 1 s before the screenshot.
- The pointer rests where the hover left it until the next mouse event. Row 4 (`hover 500,300`) is followed by row
  5 `click-row פֿאַרגלײַך`, row 9 (`hover 500,320`) by row 10 `click-row היץ־מאַפּע`: each next row starts
  with a click on a sidebar row, which moves the pointer off the chart before its screenshot. So no later row's
  screenshot can differ from its predecessor only because of a pointer resting over a chart from a hover. Rows
  whose step does not move the pointer (6, 13, 15 `click-button`, via `AXPress`) follow rows that ended with a
  click-row or click-at, not a hover. The same "resting pointer" exists already after every `click-at` (rows 8, 12);
  B adds no new case.
- Where B does matter: the row itself. A hover at a place with no selection changes nothing, and the "equals the
  previous one" test fails the row (negative control in section 4). A `hover` that misses the chart but lands on
  something with hover feedback (a sidebar row highlight, a toolbar button) could make the screenshot differ;
  500,300 and 500,320 are inside the chart (B's screenshots, and section 4 checks this), so this is a property of
  a row's coordinates, as for `click-at`, not of the step.
- Parking the pointer at the start of every row is not needed for honesty of rows 5 to 15. One gap, pre-existing
  and not B's: the pointer's position when the app launches is wherever the user or the last run left it; if it
  rests over the Trends chart, rows 1 to 3 may already show a selection and row 4's hover can then equal row 3 (a
  FAIL, never a wrong pass). A park step needs a point outside the window, which `requirePoint` refuses by design;
  follow-up F4.
- Documentation gap: `check-9.sh`'s header lists the step vocabulary without `hover` (follow-up F2, a locked file).

## 4. On the screen (2026-12-16, 21:09Z to 22:10Z)

Screen unlocked (`ioreg … | grep -c CGSSessionScreenIsLocked` printed 0 before every run). Both patches applied
in the working copy (A then B). Every run one at a time, after the lock directory was gone and
`pgrep -f 'check.sh --only W(09|10)'` found nothing for 15 s, under a wrapper that kills the process group at
15 minutes; evidence written outside the tree (`GIKH_EVIDENCE_OUT`). No leftover app process after any run.

### 4.1 Exploration (reviewer's own scratch tools, under the same GUI lock, taken and released by mkdir/rmdir)

A read-only Accessibility lister and the patched `ui` replayed the step files of the built apps; before each
`click-row`/`right-click-row` the first match was computed with the old and with the new `rowRoles`, and every
`AXHeading` was listed after each row.

- **Viewer**, launched on the project root (`״ליסטע־אַפּ.gikh`): the sidebar is an `AXOutline`; each folder row is
  `AXRow/AXOutlineRow > AXCell > [AXHeading "<folder>", AXDisclosureTriangle]`; a file row is
  `AXRow > AXCell > AXStaticText`. The only headings in the window are the folder names (`בליק`, `מאָדעל`).
  Window frame 900×472 at a cascaded origin; the triangle of the first row at window (874–889, 51–85), centre
  (881.5, 68): the patch's point is the triangle's centre.
- Launched on `מאָדעל/״ליסטע.gikh` (W10.2, W10.3, W10.5, W09e): no heading at all (the tree holds only files).
  Rows 3–4 of `Examples/viewer/screens.tsv` and W10.5's add-a-pane + `click-row ״זאַך.gikh`: old and new first
  match the same static text of the sidebar.
- **Charts**, all 15 rows: no `AXHeading` anywhere; each click-row (rows 5, 7, 10, 11, 14) has the same first match
  with and without `AXHeading`.
- **SwiftUI**, rows 1–14: headings are the sidebar sections `רעצעפּטן`, `געצײַג` and, on the editor sheet,
  `עיקרים`, `צײַט און קאָליר`, `אינגרעדיענטן`, `טריט`. None contains a click-row text; every click-row
  (rows 2, 4, 5, 8, 9) has the same first match. No heading's text equals any `click-button` title.
- **SwiftData**: not built in this workspace; not examined on the screen (by the sources, its `Section` headers
  hold no click-row text; follow-up F5).
- The only click-row whose result A changes is W10.4's `click-row בליק`: before A no match (the step failed), after
  A the folder's heading. So **no existing, passing step changes behaviour**, and since no heading holds a file
  name, **no `texts_hold` of W10.3–W10.5 can now be satisfied by a heading** in place of a file row or title.
- Expanding a folder, tried: `click-row בליק` then `key right`, or `key left`: stays collapsed (A's finding,
  confirmed). Setting `AXDisclosing` on the row: not settable. `AXPress` on the `AXHeading`: **expands, and a
  second press collapses** (a toggle). `click-at 881,68`: expands; again: collapses.
- Window at another size (resized with the Accessibility API, scratch only): at 1100 pt wide, `click-at 881,68`
  lands in the sidebar row's body (the sidebar is at the right edge), the folder stays collapsed, and
  `״הױפּט־בליק.gikh` has no row; at 760 pt the point is outside the window and `ui` refuses (NOT RUN). Either way
  W10.4 stops; it cannot pass with the folder collapsed. The app has no saved frame (`defaults read
  org.gikh.example.yi.viewer` holds only `AppleTextDirection`, no saved application state): the 900×472 size is
  the app's default from its layout code, the same on every launch until that code changes.

### 4.2 The checks

| # | Run | Working copy | Check's own line | Notes |
|---|---|---|---|---|
| 1 | W10.4 | A+B | **PASS** | screenshot looked at: the viewer's window only, `בליק` expanded, `״הױפּט־בליק.gikh` selected and in the pane |
| 2 | W10.5 | A+B | **PASS** | |
| 3 | W10.2 | A+B | **PASS** | |
| 4 | W09c.9 | A+B | **PASS** (15 of 15) | rows 4 and 9 looked at: window only; row 4 the rule and value card, row 9 one sector bright, others dimmed |
| 5 | W09b.9 | A+B | FAIL, only row 11 (manual) missing | as expected; rows 1–10, 12–14 have screenshots |
| 6 | W09c.8 | A+B | **PASS** | |
| 7 | W09b.8 | A+B | **PASS** | |
| 8 | W10.4, negative: `click-at "450,300"` (off the triangle) | A+B + throwaway edit | **FAIL**: `ui click-row ״הױפּט־בליק.gikh failed: no row or text containing …` | as required |
| 9 | W10.4, negative: the inner file expected is `״זאַך.gikh` (a real file of the other, collapsed folder) | A+B + throwaway edit | **FAIL**: `ui click-row ״זאַך.gikh failed: no row …` | as required |
| 10 | W10.4, alternative: `click-button "$FOLDER"` with `AXHeading` in `buttonRoles` | A+B + throwaway edit | **PASS** | see F1 |
| 11 | W09c.9, negative: row 4 `hover 800,450` (sidebar, off the chart; throwaway edit of `check-9.sh` rewriting the parsed rows, `Examples/` untouched) | A+B + throwaway edit | stopped in the build: `xcodebuild` killed (exit 137) | not the check's result; recorded `evidence/spurious/20261216T2205Z-revgui-W09c.9-xcodebuild-killed.log` before the rerun |
| 12 | the same, rerun | same | **FAIL**: `row 04 (trends-selection): the screenshot equals the previous one (the steps changed nothing)`, the only failing row | as required |

In every run `LOCK`, `LOCK-PINNED`, `LOCK-AFTER` failed, as expected with locked files changed in the working
copy. No run printed "this check changed files in the working tree". Not run: W09e.9 (the viewer's known abort,
task 0233), W09d.* (not asked). Screenshots: none kept.

After the runs: `jj restore scripts Tests`; `jj diff --stat scripts Tests` is empty;
`python3 -I scripts/testlock.py verify --tree-only`: `lock: 1519 locked file(s) verified`.

## 5. Findings

Blocking: none. No check can now pass wrongly, and no existing passing step changes behaviour (section 4.1).

Required for A (non-blocking, but the brief's condition for accepting a fixed point): write the coordinate's
limit where the next reader sees it, in the check and in A's README. Exact diff on top of A:

```diff
--- a/scripts/examples/check-w10.sh
+++ b/scripts/examples/check-w10.sh
@@ -294,7 +294,10 @@ texts_hold() {  # texts_hold <text>…: every text is among the window's texts (
     ui_do window
     texts_hold "$FOLDER" "$(basename "$TOP")"
     ui_do click-row "$FOLDER"
+    # The first sidebar row's disclosure triangle, in window points of the viewer's default 900x472 window
+    # (no saved frame; the sidebar is at the right edge). Another window width moves it: the click then misses,
+    # the folder stays collapsed and the click-row below fails. Arrow keys do not expand a folder (task 0224).
     ui_do click-at "881,68"
     sleep 1
     ui_do click-row "$(basename "$INNER")"
```

and in `evidence/W10/0224-proposed-lock-change/README.md`, after the table: "The point is the triangle of the
viewer's default 900×472 window (no saved frame). If the app's default size or sidebar width changes, the click
misses and W10.4 fails at `click-row ״הױפּט־בליק.gikh` (shown by the review's negative controls); retune it then."

Follow-ups (none blocks):
- **F1. A width-independent expansion.** `AXPress` on the folder's `AXHeading` toggles it (tried, and W10.4 passed
  with it, run 10). It needs one more role in `ui.swift`'s `buttonRoles` and `ui_do click-button "$FOLDER"` in
  place of `click-at "881,68"`. That widens `click-button` for every app: on the screen no heading's text equals
  a `click-button` title of charts, swiftui or the viewer; swiftdata is unchecked (F5). Diff, if chosen:
  `"AXPopUpButton", "AXTab", "AXToolbarButton", "AXLink"]` → `…, "AXLink", "AXHeading"]` in `ui.swift`, and in
  `check-w10.sh` `ui_do click-at "881,68"` → `ui_do click-button "$FOLDER"   # a folder row is an AXHeading whose AXPress expands it`.
  Since AXPress toggles, a folder already expanded would collapse and the check would fail: safe.
- **F2.** `check-9.sh`'s header (step vocabulary) and `docs/w09-test-plan.md` do not list `hover`;
  `docs/w10-test-plan.md` §W10.4 still says `key right`. Documentation of locked files, to update with the relock.
- **F3. Pre-existing weakness of `texts_hold`** (not A's): W10.3 `״זאַך.gikh`, W10.4 the inner file and W10.5
  both file names are satisfied by the sidebar's own rows; they do not prove what the pane shows. A pane check
  would read the pane header's static text (inside the `AXGroup` holding the pane's close button). The screenshot
  carries that evidence today.
- **F4. Pointer at launch** (pre-existing): the pointer rests wherever it was when W09c.9 launches the app; a
  pointer resting over the Trends chart can make row 4 equal row 3 (a false FAIL, never a false PASS). A park step
  would need a point outside the window, which `ui` refuses by design; the queue runner could move the pointer to
  a corner before GUI checks.
- **F5.** Build swiftdata and replay its step file with the heading listing before F1 is chosen, and before relying
  on `AXHeading` in `rowRoles` for its rows (by the sources no heading holds its click-row texts).
- **F6.** `Hide Sidebar` (English) in the viewer's texts listing: already reported by 0224 (defect 5), app-side.

## 6. Verdicts

VERDICT A: APPROVE WITH CHANGES (the comment in `check-w10.sh` and the README sentence of section 5, exact text
above; the patch's code lines unchanged; F1 is an option, not a condition)

VERDICT B: APPROVE
