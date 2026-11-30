# The English originals built and launched (W09x.2, first pass)

Run by the orchestrator on 2026-11-30, 16:32Z to 16:36Z, screen unlocked, one app at a time, from
copies of `.mode-a/<app>/` (full log: `evidence/W09/mode-a-launch-run.log`). For each app:
`xcodegen generate`, `xcodebuild build` (Debug, macOS), then `scripts/launch-app.sh <app> 10
<screenshot>`. Per app: `evidence/W09/<app>/mode-a/{launch.png,launch.log,build-summary.log}` and
the SHA-256 of the sources that were built, `evidence/W09/<app>/mode-a-sources.sha256`.

| App | Build | Stayed up 10 s | What the launch screenshot shows |
|---|---|---|---|
| swiftdata (Library) | succeeded | yes | three columns: sidebar with shelves and tags, five seeded books, the "no book selected" placeholder; all text Yiddish |
| viewer (GikhViewer) | succeeded | yes | only the system open panel, as the plan's risk 8 predicts for a launch with no document; the app's own window has not been seen yet |
| swiftui (RecipeBook) | succeeded | yes | sidebar with two recipes and the style showcase, the "choose a recipe" placeholder; the sidebar is narrow and cuts the recipe names off after four letters |
| charts (WeatherCharts) | succeeded | yes | the trends chart with four cities, the sidebar of five screens, the city toggles |

Each build printed one `warning:` line, Xcode's own about CoreSimulator being out of date; none
from the apps' sources.

## What this does and does not show

- It shows every original builds and launches. That was unknown for the viewer.
- It is the launch screen only. The other screens of each app's `SCREENS.md`, the viewer with a
  document open (its nine launch risks), gestures, charts selection and scrolling are not seen
  yet; they need the screenshot helper of the W09 checks (and Accessibility permission,
  QUESTIONS.md I1).

## Observations for the user and for W09

1. **Layout direction.** The apps show Yiddish text in a left-to-right layout: the sidebar is on
   the left and titles sit at the leading (left) edge. The system lays windows out by the
   user's language, and these runs used the machine's English setting. Whether the example apps
   should force a right-to-left layout was question I4; the user has since decided they lay out right to left (D-0079, task 0119).
2. **charts:** the chart-type picker reads `Line`, `Area`, `Points` in English. These are the
   enum's case names shown through `rawValue.capitalized`; after conversion the case names are
   Yiddish and so is the picker (plan §1.3). To be confirmed on the Yiddish build's screenshot.
3. **swiftui:** the sidebar's recipe names are truncated (`האָני…`); the default column width is
   too small for the text. A fix belongs in the original before conversion (plan Q23).
4. **swiftdata:** launched without `--in-memory`; the five books are the seed data of a fresh
   store. `launch-app.sh` passes no arguments, so the deterministic launch the app's `SCREENS.md`
   asks for needs the W09 helper.

## Correction, 2026-11-30 (orchestrator)

The viewer's first `launch.png` (commit `5cdf7ff`) showed the system open panel with the user's
own `~/Documents` folder names. It is replaced at the head by the launch with a document. The old
image remains in the pushed history until the user decides whether to rewrite it. Rule from now
on: a screenshot is looked at before it is committed, and none that shows a system file panel or
anything outside the app's own window goes into the repository. The apps were then changed to lay
out right to left (task 0119, `evidence/W09/rtl-report.md`), and every `launch.png` here was
retaken after that change.
