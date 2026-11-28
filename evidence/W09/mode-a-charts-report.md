# W09c Mode A report: Charts app (WeatherCharts)

Location: `/Users/yankee/Documents/Projects/gikh/.mode-a/charts/` (gitignored).

## What the app does
A weather explorer with built-in, deterministic sample data (four fictional places, 180 daily readings each: temperature, rainfall, sunshine hours). A `NavigationSplitView` sidebar lists five chart screens and a place filter. The toolbar switches the measurement and has a "Shuffle Data" button that regenerates the data with animation.

- Trends: line, area or point chart (segmented picker), average rule, drag selection with annotation card.
- Comparison: monthly averages, grouped or stacked bars.
- Conditions: sector chart, donut or pie, angle selection.
- Heat Map: place by month rectangles with a gradient scale.
- Explorer: scrollable daily bars, tap selection through `chartOverlay`.

## Files (Swift lines)
| File | Lines |
|---|---|
| Sources/Models.swift | 114 |
| Sources/WeatherStore.swift | 90 |
| Sources/WeatherChartsApp.swift | 76 |
| Sources/TrendsScreen.swift | 100 |
| Sources/ComparisonScreen.swift | 60 |
| Sources/ConditionsScreen.swift | 56 |
| Sources/HeatMapScreen.swift | 33 |
| Sources/ExplorerScreen.swift | 70 |
| Total | 599 |

Other files: `project.yml`, `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md` (114 words), `SCREENS.md`.

## Build
```
cd /Users/yankee/Documents/Projects/gikh/.mode-a/charts
xcodegen generate && xcodebuild -scheme WeatherCharts -configuration Debug -derivedDataPath .build/dd build
```
Run from a clean `.build/dd`, in the foreground. Result: `** BUILD SUCCEEDED **`, exit status 0, zero compiler warnings (the settings treat warnings as errors; the only "warning:" line in the log is the build-tool note "Metadata extraction skipped, no AppIntents.framework dependency found", plus the Xcode plug-in loading noise for DVTCoreDeviceCore and CoreSimulator, which are environment messages, not compiler diagnostics).

App: `/Users/yankee/Documents/Projects/gikh/.mode-a/charts/.build/dd/Build/Products/Debug/WeatherCharts.app`

## Not launched
The app was not launched and no screenshots were taken, as instructed. Runtime behaviour (selection gestures, scrolling, animation) is therefore unverified; only compilation is.

## Uncertainties
- Line count is 599, at the top of the 350-600 range; I trimmed code (and dropped a breakdown side panel on Conditions) to fit. Several one-line members are denser than idiomatic style.
- `position` (on a `CaseIterable` extension, `AllCases.Index == Int`) is an identifier a later translation must treat as ordinary English; `wobble`, `wetness` and `phase` are real words but unusual. `sunshine` and `rainfall` are single compound words.
- `cityColorScale()`/`conditionColorScale()` return `some View`, so they must come after `Chart`-only modifiers if any are added.
- Strings use `°C` and `"h"`/`"mm"` units; SF Symbol names are string literals (`chart.xyaxis.line` etc.).
- `.chartForegroundStyleScale(range: Gradient(...))` and `chartXSelection`/`chartAngleSelection` need macOS 14+; deployment target is 27.
- The sample data uses `sin` for noise; `sin` is a short math name, a function from Foundation, not declared by the app.
- SYMBOLS.md was written by hand from the sources, not machine-extracted; spot-check it.

VERDICT: BUILT, NOT LAUNCHED
