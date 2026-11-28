# W09c.1 Checklist: Charts area to source location

| Charts area | Where it is exercised |
|---|---|
| `Chart` (content builder form) | Sources/TrendsScreen.swift:26, Sources/ExplorerScreen.swift:31 |
| `Chart(_:content:)` (data form) | Sources/ComparisonScreen.swift:17, Sources/ConditionsScreen.swift:31, Sources/HeatMapScreen.swift:9 |
| `BarMark` | Sources/ComparisonScreen.swift:19 and :29 (stacked and grouped), Sources/ExplorerScreen.swift:33 |
| `LineMark` | Sources/TrendsScreen.swift:72 |
| `PointMark` | Sources/TrendsScreen.swift:81 |
| `AreaMark` (`stacking: .unstacked`) | Sources/TrendsScreen.swift:76 |
| `RuleMark` | Sources/TrendsScreen.swift:30 (y), :37 (x, selection), Sources/ExplorerScreen.swift:40 |
| `SectorMark` (pie and donut, `innerRadius`, `angularInset`) | Sources/ConditionsScreen.swift:32 |
| `RectangleMark` (heat map) | Sources/HeatMapScreen.swift:10 |
| `.value(_:_:)` with `String` | Sources/TrendsScreen.swift:73 (city name) |
| `.value(_:_:)` with `Double` | Sources/TrendsScreen.swift:72 (y), Sources/HeatMapScreen.swift:14 |
| `.value(_:_:)` with `Date` | Sources/TrendsScreen.swift:72 (x) |
| `.value(_:_:unit:)` with a calendar unit | Sources/ComparisonScreen.swift:19 (`.month`), Sources/ExplorerScreen.swift:34 (`.day`) |
| `.value(_:_:)` with `Int` | Sources/ConditionsScreen.swift:33 |
| `foregroundStyle(by:)` | Sources/TrendsScreen.swift:73, Sources/ComparisonScreen.swift:20, Sources/ConditionsScreen.swift:38, Sources/ExplorerScreen.swift:37, Sources/HeatMapScreen.swift:14 (continuous) |
| `symbol(by:)`, `symbolSize` | Sources/TrendsScreen.swift:83, :84 |
| `position(by:)` (grouped bars) | Sources/ComparisonScreen.swift:21 |
| Stacked vs grouped bars | Sources/ComparisonScreen.swift:18 (`if layout == .grouped`) and :28 |
| `interpolationMethod` | Sources/TrendsScreen.swift:74 (`.catmullRom`), :79 (`.monotone`) |
| `annotation` | Sources/TrendsScreen.swift:33, :39 (with `overflowResolution`), Sources/ComparisonScreen.swift:23, Sources/HeatMapScreen.swift:15 |
| `chartXAxis`, `AxisMarks`, `AxisValueLabel`, `AxisGridLine`, `AxisTick` | Sources/TrendsScreen.swift:48-54, Sources/ComparisonScreen.swift:35, Sources/HeatMapScreen.swift:22 |
| `chartYAxis` (custom label closure with `AxisValue.as`) | Sources/ComparisonScreen.swift:40-49, Sources/TrendsScreen.swift:55, Sources/ExplorerScreen.swift:49 |
| `chartYAxisLabel` | Sources/TrendsScreen.swift:61 |
| `chartLegend` | Sources/TrendsScreen.swift:62 (position, alignment, spacing), Sources/ComparisonScreen.swift:50 (`.visible`), Sources/ConditionsScreen.swift:43, Sources/HeatMapScreen.swift:27, Sources/ExplorerScreen.swift:52 |
| `chartXScale`, `chartYScale` domains | Sources/TrendsScreen.swift:45, :46 |
| `chartForegroundStyleScale` (domain and range) | Sources/Models.swift:108, :112 (used at Sources/TrendsScreen.swift:47, Sources/ComparisonScreen.swift:34, Sources/ConditionsScreen.swift:41, Sources/ExplorerScreen.swift:45) |
| `chartForegroundStyleScale(range: Gradient)` | Sources/HeatMapScreen.swift:21 |
| `chartXSelection` | Sources/TrendsScreen.swift:44 |
| `chartAngleSelection` | Sources/ConditionsScreen.swift:42 |
| `chartOverlay` with a gesture and `ChartProxy` (`plotFrame`, `value(atX:as:)`) | Sources/ExplorerScreen.swift:53-65 |
| `chartScrollableAxes`, `chartXVisibleDomain`, `chartScrollPosition` | Sources/ExplorerScreen.swift:46, :47, :48 |
| `chartBackground`, `chartPlotStyle` | Sources/ConditionsScreen.swift:44, Sources/ComparisonScreen.swift:51 |
| Picker switching chart kinds | Sources/TrendsScreen.swift:11 (line, area, points), Sources/ComparisonScreen.swift:10 (stacked, grouped), Sources/ConditionsScreen.swift:22 (donut or pie, toggle) |
| Animation when data changes | `.animation(_:value:)` at Sources/TrendsScreen.swift:63, Sources/ComparisonScreen.swift:54-55, Sources/ConditionsScreen.swift:53, Sources/HeatMapScreen.swift:28, Sources/ExplorerScreen.swift:67; `withAnimation` at Sources/WeatherChartsApp.swift:43, `Binding.animation` at Sources/ConditionsScreen.swift:22 |
| `@ChartContentBuilder` | Sources/TrendsScreen.swift:67 |

Other language features: `@Observable` store Sources/WeatherStore.swift:5; `Dictionary(grouping:by:)` Sources/WeatherStore.swift:63 and :74; `reduce` Sources/Models.swift:94 and Sources/ConditionsScreen.swift:11; `sorted` Sources/WeatherStore.swift:70; `map` Sources/WeatherStore.swift:48; key paths Sources/Models.swift:35 and Sources/WeatherStore.swift:54; generic constrained protocol extension Sources/Models.swift:5 and `Sequence` extension Sources/Models.swift:91; `Calendar`/`Date` arithmetic Sources/Models.swift:86-87 and Sources/WeatherStore.swift:9; `.formatted(...)` Sources/Models.swift:103 and Sources/ComparisonScreen.swift:25; `NavigationSplitView` Sources/WeatherChartsApp.swift:22; `enum` with `CaseIterable` Sources/Models.swift:11; `Identifiable` structs Sources/Models.swift:60-80.
