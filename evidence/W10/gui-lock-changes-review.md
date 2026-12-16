# Review of two proposed GUI lock changes (0224 tuning, 0234 hover)

Independent reviewer (Opus 5.5), 2026-12-16, one round. Wrote none of the patches. Workspace `.worktrees/t0224`
at `43d87c71`. Patches: A = `evidence/W10/0224-proposed-lock-change/0224-tuning.patch`,
B = `evidence/W09/0234-proposed-lock-change/0234-hover.patch`.

Status of this file: written after the reading part (steps 1 to 3); the screen part (step 4) is appended below.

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
