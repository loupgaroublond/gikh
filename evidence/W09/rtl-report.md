# Task 0119: the example apps lay out right to left (rtl-probe)

Run on 2026-11-30, 16:47Z to 17:25Z, by rtl-probe. Machine: macOS 27, Xcode 27.2, system language
English (`AppleLanguages = (en-US)`). Every launch first checked that the screen was unlocked. The
screen was locked from 16:47Z to 16:53Z and again for a few minutes around 16:55Z; nothing was
launched while it was locked. The five launches made before the second lock found no window (the
`ioreg` check passed, but the window lookup came back empty). Their logs count; their screenshots
were not used. One app ran at a time, and every app was stopped. The repository's GUI check scripts
were not run.

## Summary

- **Why the localization route did not flip anything.** This Mac has
  `AppleTextDirection = 0` in `/Library/Preferences/.GlobalPreferences.plist`, which is the
  machine-wide domain (written 2 October with `AppleLanguages = (en-US)`, presumably by Setup
  Assistant). While that key is NO, AppKit lays out left to right whatever the app's localization
  is. That holds even for a Hebrew localization with `-AppleLanguages (he)` (probe `helproj-forced`).
  `yi` itself is right to left for Foundation:
  `Locale.Language(identifier: "yi").characterDirection == .rightToLeft`, and
  `NSLocale.characterDirection(forLanguage: "yi") == .rightToLeft` (raw value 2, the same as `he` and
  `ar`).
- **What does flip.** `AppleTextDirection = YES` in any domain above the machine-wide one, together
  with *either* a right-to-left localization (`yi` or `he`) *or* `NSForceRightToLeftWritingDirection = YES`.
  `AppleTextDirection` alone, with an English localization, does not flip anything (probe
  `none-textdironly`). A registered default (`register(defaults:)`) loses to the machine-wide NO.
- **Recommendation, applied to all four originals.** Set the development language to Yiddish in
  `project.yml` (`options: developmentLanguage: yi`, which makes `CFBundleDevelopmentRegion = yi`).
  Add one line to the app's `init()`:
  `UserDefaults.standard.set(true, forKey: "AppleTextDirection")`. The whole window mirrors
  exactly as it does for a Hebrew-localized app with RTL enabled. That covers the sidebar, toolbar,
  title, lists, disclosure chevrons, sheets, the open panel, the viewer's split panes and its
  NSTextView scroller, and the charts' axes and legends. The traffic lights stay at the top left,
  as they do in a native Hebrew app.
- **Costs.** Three new framework symbols: `Foundation.UserDefaults`, `UserDefaults.standard` and
  `UserDefaults.set(_:forKey:)`. Two names stay English after `to-yiddish`: `Defaults` (in
  `UserDefaults`) and `set`. The defaults key `"AppleTextDirection"` stays English inside a string
  literal. The viewer needs one more edit: `panes.reversed()` becomes `panes`, because the split
  view now follows the layout direction by itself.
- **The rebuilt apps.** All four built and launched, and each now shows a mirrored window
  (screenshots below). The viewer's own window was seen for the first time.
- **Round trip.** A→B→A of the edited originals is byte-exact: 35/35 files, `verify` reports no
  problems.

## 1. Experiments (RecipeBook probe, then GikhViewer probe)

**Probe.** This is a scratch copy of `.mode-a/swiftui` with a different bundle id,
`org.gikh.probe.rtl`, so that the real app's defaults were not touched. Its defaults and saved
state were deleted before each run. Its `App.init` and root view log the following to a file:
`NSApp.userInterfaceLayoutDirection`, the root SwiftUI `layoutDirection`,
`Bundle.main.preferredLocalizations`, `Locale.preferredLanguages` and the `AppleTextDirection` /
`NSForceRightToLeftWritingDirection` values. It applies a mechanism chosen by the `RTL_MODE`
environment variable. One build was made, and the bundle variants are copies with an edited
`Info.plist` and lproj set, re-signed ad hoc.

The probe sources are in `evidence/W09/rtl/probe/`. The launcher, `plaunch.sh`, is modelled on
`scripts/launch-app.sh` and adds environment variables, arguments and document launches. Every log
is in `evidence/W09/rtl/probe-logs.txt`.

`NSApp` was still nil inside `App.init` in every run. This is why a default written there is read in
time.

| Probe | What it is | NSApp | SwiftUI root | Screenshot |
|---|---|---|---|---|
| none | original bundle (dev region en, no lproj) | LTR | LTR | `rtl/01-none-ltr.png` |
| devyi | `CFBundleDevelopmentRegion = yi`, no lproj (orchestrator attempt 1) | LTR | LTR | (screen locked; log only) |
| devyi-forced | the same + `-AppleLanguages (yi)` (attempt 2) | LTR | LTR | log only |
| yilproj | `yi.lproj/Localizable.strings`, dev region yi (attempt 3) | LTR | LTR | log only |
| yilproj-forced | yi.lproj + `-AppleLanguages (yi)` | LTR | LTR | log only |
| helproj-forced | he.lproj + `-AppleLanguages (he)` (control) | **LTR** | LTR | log only |
| yiloc / mixed | `CFBundleLocalizations = [yi]` / `CFBundleAllowMixedLocalizations` | built, not launched: the first five rows show that localization alone cannot flip while the machine-wide key is NO | | |
| none-register | `UserDefaults.standard.register(defaults:)` of both keys in `App.init` | LTR (`AppleTextDirection` reads 0: the registration domain loses) | LTR | — |
| none-env | `.environment(\.layoutDirection, .rightToLeft)` on the WindowGroup root | LTR | RTL | `rtl/02-swiftui-environment.png` |
| none-env-sheet | the same, with the editor sheet open | LTR | RTL | `rtl/03-swiftui-environment-sheet.png` |
| none-textdironly | `-AppleTextDirection YES` only (English localization) | **LTR** | LTR | — |
| none-args | `-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES` (Xcode's RTL pseudolanguage) | RTL | RTL | `rtl/04-args-textdirection-and-force.png` |
| none-volatile / none-setpersist | `AppleTextDirection` YES in the volatile argument domain / via `set(_:forKey:)` | LTR | LTR | — |
| none-volatile-regforce / none-setpersist-regforce | the same + `NSForceRightToLeftWritingDirection` registered | RTL | RTL | `rtl/05-code-textdirection-and-force.png` |
| helproj-textdir | he.lproj + `-AppleLanguages (he) -AppleTextDirection YES` (what a Hebrew system looks like) | RTL | RTL | `rtl/06-he-localization-plus-textdirection.png` |
| yilproj-textdir | yi.lproj + `-AppleTextDirection YES`, system language English | RTL | RTL | log |
| yilproj-yi-textdir | the same + `-AppleLanguages (yi)` | RTL | RTL | log |
| **devyi-setpersist** | **dev region yi, no lproj, `UserDefaults.standard.set(true, forKey: "AppleTextDirection")` in `App.init`: the recommendation** | **RTL** | **RTL** | `rtl/07-recommended-yi-plus-textdirection.png` |
| devyi-setpersist-sheet | the same, with the editor sheet open | RTL | RTL | `rtl/08-recommended-sheet.png` |

### What each working mechanism flips

**A. SwiftUI environment only** (`.environment(\.layoutDirection, .rightToLeft)` on each scene's
root). It needs no new symbols: `environment(_:_:)`, `layoutDirection` and `rightToLeft` are already
in `bibliotek/selection.yaml`.

- Flips: the NavigationSplitView puts its sidebar on the right; the toolbar items are mirrored; List
  rows, section headers and the detail content are mirrored. The viewer's `HSplitView` also follows
  it (`rtl/10-viewer-swiftui-environment.png`: the panes swap).
- Does not flip:
  - Sheets: the editor sheet is fully left to right (labels left, controls right, buttons on the
    right; `rtl/03`), because a sheet is a new hosting root that does not inherit the environment.
  - Window chrome: the traffic lights stay top left above the detail column, next to the sidebar
    that has moved right.
  - AppKit's own direction: `NSApp.userInterfaceLayoutDirection` stays LTR, so menus, open panels
    and alerts stay left to right.
- Toolbar items go into the `>>` overflow: the viewer's two buttons and the sidebar title, which is
  truncated to `ה…`.
- On a Yiddish or Hebrew system it gives the same result, since it is forced.
- Verdict: half a mirror. Every sheet would need the modifier again.

**B. `AppleTextDirection` + `NSForceRightToLeftWritingDirection`** (launch arguments, or code in
`App.init`: `set` / volatile argument domain for the first key, `register` is enough for the
second).

- Flips: everything AppKit and SwiftUI lay out, including sheets.
- Also moves the traffic lights to the top right (`rtl/04`, `rtl/05`). A native right-to-left app
  does not do that (`rtl/06`, Hebrew localization).
- Also forces the natural writing direction of all text to right to left.
- Cost: two keys, `UserDefaults` / `standard` / `set(_:forKey:)` / `register(defaults:)`, and no
  project change.

**C. Recommended: Yiddish development language + `AppleTextDirection`.** This is the native path:
the app is localized in Yiddish, and the `AppleTextDirection` line turns right-to-left layout on in
the app's own defaults domain. Without it, the machine-wide NO on this English Mac turns it off.

- Flips (`rtl/07`, `rtl/08`, and the four launch screenshots below):
  - sidebar on the right;
  - toolbar items mirrored (search field and leading items on the left), window title at the right
    of the detail column;
  - List rows, section headers, disclosure chevrons (pointing left on the right edge) and badges
    mirrored;
  - sheets mirrored (form labels on the right, controls and sliders mirrored, buttons on the left);
  - the system open panel mirrored (`viewer/mode-a/launch.png`);
  - the viewer's `HSplitView` and the NSTextView's scroller (scroller on the left);
  - Swift Charts: y-axis labels on the right, legend right to left, time axis mirrored (§3).
- Does not move: the traffic lights stay top left, exactly as in the Hebrew control `rtl/06`.
- Bonus: Swift Charts now labels the months in Yiddish (`יאַנ`, `פֿעב`, `מערץ` …; before, `Jan`,
  `Feb`), because the app runs in the `yi` localization.
- Not seen: the menu bar and menus (only windows were captured), context menus, and alerts other
  than the viewer's error alert.
- **On a Yiddish or Hebrew system:** the line sets the key in the app's own domain, so the app is
  right to left there too.
  - Unseen: whether such a Mac has `AppleTextDirection` YES or no key machine-wide. If it does, the
    localization alone would already flip and the line is redundant but harmless.
  - The probes with `-AppleLanguages (yi)` and `(he)` stand for a per-app language choice. Without
    the key they stayed LTR on this Mac, and with it they flipped.
- **Side effect:** `set` persists. Each app's preferences now hold `AppleTextDirection = 1`
  (confirmed for `org.gikh.example.{RecipeBook,WeatherCharts,Library,viewer}`). If the line is ever
  removed, `defaults delete <bundle id> AppleTextDirection` clears it. No non-persistent way exists
  that is equally short: `register(defaults:)` loses to the machine-wide NO, and
  `setVolatileDomain(_:forName: UserDefaults.argumentDomain)` works but replaces the argument
  domain and adds more symbols.

## 2. Recommendation and its costs

Mechanism C, for the following reasons:

- It mirrors the whole window, sheets and panels included. That is what D-0079 asks for.
- It is what a real Yiddish app would do. Its development language is Yiddish, and the result looks
  identical to a native Hebrew app.
- It costs one project-file line, which stays English (allowed), and one code line per app.

**Costs**, for the library lane. These are not edited by me, and `bibliotek/` and `lexicon/` are
untouched.

- **Selection (3 symbols, none present today):**
  - `{namespace: Foundation, english: UserDefaults}`
  - `{namespace: Foundation.UserDefaults, english: standard}`
  - `{namespace: Foundation.UserDefaults, english: "set(_:forKey:)"}` (the `Bool` overload is the one
    called)
- **Words:**
  - `Defaults`: no lexicon word, so `UserDefaults` becomes `״באַניצער־Defaults`.
  - `set`: has two senses (שטעלן, מענגע) and no dictionary entry chooses one, so it stays `set`. It
    needs an entry choosing שטעלן for `UserDefaults.set(_:forKey:)`.
  - `standard` (סטאַנדאַרט) and `forKey` (פֿאַר־שליסל) already convert.
- **English left in Mode B:** the string literal `"AppleTextDirection"`. It is a system defaults key
  and must stay byte-identical, like a bundle id. latin.py does not count string text, but a reader
  of the `.gikh` sees it. A decision for the user: it can stay as data, or be hidden behind a named
  constant (which only moves it).

## 3. Charts: the time axis

With C, the system mirrors the x-axis: time runs right to left, January at the right edge and June
at the left. The y-axis labels sit on the right and the legend reads right to left
(`charts/mode-a/launch.png`; before: `git show HEAD:evidence/W09/charts/mode-a/launch.png`).

I kept the system's behaviour (the default the brief asked for), because that is what Swift Charts
does for every right-to-left app. **Choice for the user:** if time should run left to right, add
`.environment(\.layoutDirection, .leftToRight)` to each `Chart`. That costs
`LayoutDirection.leftToRight` in the selection (absent today; `rightToLeft` is there) and one line
per chart in five screens.

## 4. The edits made to the originals (in place in `.mode-a/`, git-ignored)

The full diff is `evidence/W09/rtl/originals.diff`. Every changed line:

- `swiftui/project.yml`, `charts/project.yml`, `swiftdata/project.yml`, `viewer/project.yml`:
  `+  developmentLanguage: yi` under `options:`. The viewer's `Support/Info.plist` already says
  `CFBundleDevelopmentRegion = $(DEVELOPMENT_LANGUAGE)`, so it follows; all four built bundles show
  `CFBundleDevelopmentRegion => "yi"`.
- `swiftui/Sources/RecipeBookApp.swift` and `charts/Sources/WeatherChartsApp.swift`: after the
  `@State` store, a new block:
  ```swift
      init() {
          UserDefaults.standard.set(true, forKey: "AppleTextDirection")
      }

  ```
- `viewer/Sources/CodeViewerApp.swift`: the same block as the first member of `CodeViewerApp`.
- `swiftdata/Sources/LibraryApp.swift`: the line
  `        UserDefaults.standard.set(true, forKey: "AppleTextDirection")` added as the first line of
  the existing `init()`.
- `swiftui/Sources/ContentView.swift` (the layout defect):
  `+        .navigationSplitViewColumnWidth(min: 200, ideal: 240)` on `SidebarView`'s list, after
  `.searchable`. The symbol `navigationSplitViewColumnWidth(min:ideal:max:)` is already in the
  selection. The recipe names are now shown in full (`האָניק־לעקער`, `פּאַמידאָרן־זופּ`,
  `טעלער־סטודיע`).
- `viewer/Sources/PaneViews.swift`: `ForEach(workspace.panes.reversed())` becomes
  `ForEach(workspace.panes)`.
  - Why: `HSplitView` now follows the layout direction, so `reversed()` put the first pane on the
    left (`rtl/11-viewer-recommended-with-reversed.png`). Without it, the first pane is on the right
    and the second on its left (`rtl/12-viewer-final-two-panes.png`).
  - The doc comment above (the first pane is on the right) stays true.
  - The viewer's two per-view `.environment(\.layoutDirection, .rightToLeft)` modifiers are now
    redundant. I left them, to keep the edit minimal.

## 5. Rebuilt and relaunched (W09x.2 evidence, replaced)

Per app:
- Copy `.mode-a/<app>` to scratch, without `.build` and `.xcodeproj`.
- `xcodegen generate --spec project.yml`.
- `xcodebuild build -project <Name>.xcodeproj -scheme <Name> -configuration Debug -destination "platform=macOS" -derivedDataPath <scratch>/dd`.
- `bash scripts/launch-app.sh <App.app> 8 evidence/W09/<app>/mode-a/launch.png`.
- `mode-a-sources.sha256` regenerated from `.mode-a/<app>` (`find Sources -type f | LC_ALL=C sort | xargs shasum -a 256`), and checked identical to the built copy's.
- DerivedData deleted before the next app.

Every build printed `** BUILD SUCCEEDED **`. The only `warning:` line is Xcode's
`appintentsmetadataprocessor` "Metadata extraction skipped" (plus the CoreSimulator/DVT noise); there
are none from the sources. `build-summary.log` was rewritten from this run.

| App | Launch log | What `launch.png` shows |
|---|---|---|
| swiftui | `launch-app: still running after 8s … app ran 8s and was stopped` | The sidebar is on the right with full names, and `+` and the sidebar toggle sit above it. The window title is at the right of the detail column and the search field on the left. The placeholder is centred. The favourites toggle's bar background is narrower than the sidebar (pre-existing, cosmetic). |
| charts | the same | Sidebar on the right; mirrored chart (§3), Yiddish month labels, city toggles right-aligned with their checkboxes on the right. The hover annotation, from the pointer resting over the chart, is clipped at the top under the toolbar (not new; seen only now). The picker still reads `Line / Area / Points` (known, fixed by conversion). |
| swiftdata | the same | Three columns mirrored: sidebar (shelves, tags with counts on the left) at the right, then the book list, then the placeholder. |
| viewer | the same | **Replaced by the orchestrator:** the no-document launch shows only the system open panel, which lists the user's own `~/Documents` folder names, so that screenshot is not in the repository. `viewer/mode-a/launch.png` is now a copy of `launch-with-document.png` (the viewer opened with a sample file from a copy outside `~/Documents`). |

**Viewer with a document**, `evidence/W09/viewer/mode-a/launch-with-document.{png,log}`:
- Command: `open -n -a GikhViewer.app <file>` through my launcher, 8 s, screenshot, stop.
- The file was `״ליסטע־אַפּ.gikh` from a **scratch copy** of `.mode-a/viewer/Samples/בײַשפּיל`
  (`diff -r`: identical).
- Opening the same file at its repository path failed with the app's alert "The document
  “״ליסטע־אַפּ”.gikh could not be opened." (`rtl/13-viewer-document-in-repo-not-opened.png`). This
  failure held after `lsregister -f` of the built app, and under a different bundle id. The same
  build opened the scratch copy at once.
- The repository is under `~/Documents`, and its file carries a `com.apple.macl` attribute. **My
  inference, not verified:** macOS's privacy protection of `~/Documents` blocks the non-sandboxed
  app, not a stale Launch Services claim. Launch Services does hold 12+ stale `GikhViewer`
  registrations of `org.gikh.source`.

What the screenshot answers, from the nine launch risks of `docs/w09-test-plan.md` §4 R1:

1. **Markers drawn as visible glyphs:** answered, no. No marker is visible anywhere.
2. **RTL paragraph style not taking effect:** answered, it takes effect. Every line is right-aligned
   and indentation grows from the right. The three closing lines step correctly from innermost to
   outermost. A trailing-comment line was not in this file.
3. **Hebrew falls back to a proportional font:** answered, partly. The Yiddish letters are drawn
   widely spaced (monospaced advance with a fallback font), and the indentation still aligns.
   Accepted per the plan; note it for the user.
4. **`open -a` refused:** answered, works for a file outside `~/Documents`. Refused for the file in
   the repository (see above). W10.1 should open samples from a copy outside `~/Documents`, or the
   app needs permission to that folder.
5. **Clicking the NSTextView does not focus the pane:** not answered (no clicks).
6. **HSplitView dynamic panes:** answered by the probe only (`rtl/12`, final code plus a two-pane
   start hook).
   - Order: correct.
   - Defect: the right-hand pane runs under the sidebar column and is clipped. The same clipping
     existed before the change at the window's other edge (`rtl/09-viewer-before-two-panes.png`).
     It needs a fix in `PaneSplitView`/`DocumentWindow`. That fix is not made here.
7. **RTL sidebar rows and disclosure triangles:** answered, partly. Rows are right-aligned with the
   folder chevrons on the left end pointing left (collapsed). Expanding and the selection loop are
   not seen.
8. **No document gives only the open panel:** confirmed (`launch.png`).
9. **Sibling files not readable:** answered, readable. The sidebar lists the sibling folders
   `בליק` and `מאָדעל` (from the scratch location).

## 6. Round trip of the edited originals

The tool used was `.worktrees/verify/.build/debug/gikh` (at `fe33a75`), run with
`to-yiddish <.mode-a/app/Sources> -o b --project <dir with the app's לעקסיקאן.yaml> --module <M>`,
then `to-english b -o c`, then `cmp` per file, `verify b`, and `latin.py` (from design-w09). The
script is `rt.sh` in my scratch.

```
swiftui: files 8 ty=0 te=0 exact 8/8 verify=0 (verified 8 files: no problems) warn=2 latin tokens: 2
charts: files 8 ty=0 te=0 exact 8/8 verify=0 (verified 8 files: no problems) warn=2 latin tokens: 2
swiftdata: files 10 ty=0 te=0 exact 10/10 verify=0 (verified 10 files: no problems) warn=2 latin tokens: 2
viewer: files 9 ty=0 te=0 exact 9/9 verify=0 (verified 9 files: no problems) warn=2 latin tokens: 7
```

- Baseline before the edits: the same, with `warn=0` and latin tokens 0/0/0/5. The viewer's 5 are
  the known hex literals.
- The two new warnings, identical in each app:
  ```
  <App>.swift:8:9: warning: no lexicon word for "Defaults"; it stays English in "UserDefaults"
  <App>.swift:8:31: warning: "set" has several senses (שטעלן, מענגע) and no dictionary entry chooses one; it stays English in "set"
  ```
- The Mode B line:
  `⁦״באַניצער־Defaults⁩.סטאַנדאַרט.⁦set⁩(אמת, פֿאַר־שליסל: ⁨"AppleTextDirection"⁩)`.
- The sidebar-width line and the viewer change add nothing.

**Work for the library lane (exactly):** the three selection entries and two word items of §2. No
other symbol is new.

## 7. Still wrong or unseen

- The menu bar and menus under RTL, context menus, and the swiftui/charts/swiftdata screens beyond
  launch (sheets seen only in the probe).
- The viewer: clipping of the second pane (risk 6); `~/Documents` access (risk 4); clicks (risk 5).
- Charts: the clipped hover annotation; the time-axis choice is the user's.
- Behaviour on a Mac set up in Yiddish or Hebrew is inferred, not seen.
- `evidence/W09/mode-a-launches.md` still describes the first-pass screenshots (left to right). The
  orchestrator should update it or point it here.

## Choices no decision settles (for DECISIONS.md)

1. Mechanism C (dev region `yi` + `AppleTextDirection` in `App.init`) over the SwiftUI environment
   (does not reach sheets or AppKit) and over `NSForceRightToLeftWritingDirection` (moves the traffic
   lights, unlike native RTL).
2. The English defaults key stays as a string literal in Mode B.
3. Charts keep the system's mirrored time axis.
4. Sidebar width for swiftui: `min: 200, ideal: 240`.
5. The viewer's redundant per-view `layoutDirection` modifiers are kept.
6. The viewer's with-document evidence uses a scratch copy of the samples (identical by `diff -r`)
   because of the `~/Documents` refusal.

## Files added or changed

- In `.mode-a/` (git-ignored): the 4 `project.yml`, `swiftui/Sources/{RecipeBookApp,ContentView}.swift`,
  `charts/Sources/WeatherChartsApp.swift`, `swiftdata/Sources/LibraryApp.swift`,
  `viewer/Sources/{CodeViewerApp,PaneViews}.swift`.
- `evidence/W09/{swiftui,charts,swiftdata,viewer}/mode-a/{launch.png,launch.log,build-summary.log}`
  (replaced).
- `evidence/W09/{swiftui,charts,swiftdata,viewer}/mode-a-sources.sha256` (regenerated).
- `evidence/W09/viewer/mode-a/launch-with-document.{png,log}` (new).
- `evidence/W09/rtl/`: 13 screenshots (downscaled to 1200 px), `probe-logs.txt`, `originals.diff`,
  `probe/{RecipeBookApp-probe.swift,CodeViewerApp-probe.swift,plaunch.sh}`.
- `evidence/W09/rtl-report.md` (this file).

Not touched: `bibliotek/`, `lexicon/`, `Tests/`, `scripts/`; no jj/git writes.

## What I deleted, and space

- Deleted:
  - every DerivedData (`<scratch>/dd`, after each app) and every scratch app copy and built probe
    bundle;
  - the probe `.xcodeproj`s, the scratch sample copy, and the candidate source copies.
- Unregistered from Launch Services: every probe bundle (`lsregister -u`) and the final viewer build.
- Cleared: the probe bundle ids' defaults and saved state (`org.gikh.probe.rtl`,
  `org.gikh.probe.viewer`).
- Left: the real apps' defaults domains, which now hold `AppleTextDirection = 1` and the old
  split-view frames.
- Scratch `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/rtl-probe` is 12 MB (logs, screenshots,
  round-trip outputs).
- I created no build directory in the workspace.
- `.mode-a/{cli,swiftui,charts,swiftdata,viewer}/.build` (about 120 MB each) are not mine and were
  left alone.
- Free space at the end: 22 GB.

VERDICT: DONE
