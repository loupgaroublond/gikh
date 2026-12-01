# W09c.1 Checklist: Charts area to source location

| Charts area | Where it is exercised |
|---|---|
| `Chart` (content builder form) | TrendsScreen.gikh:26, ExplorerScreen.gikh:31 |
| `Chart(_:content:)` (data form) | ComparisonScreen.gikh:17, ConditionsScreen.gikh:31, HeatMapScreen.gikh:9 |
| `BarMark` | ComparisonScreen.gikh:19 and :29 (stacked and grouped), ExplorerScreen.gikh:33 |
| `LineMark` | TrendsScreen.gikh:72 |
| `PointMark` | TrendsScreen.gikh:81 |
| `AreaMark` (`stacking: .unstacked`) | TrendsScreen.gikh:76 |
| `RuleMark` | TrendsScreen.gikh:30 (y), :37 (x, selection), ExplorerScreen.gikh:40 |
| `SectorMark` (pie and donut, `innerRadius`, `angularInset`) | ConditionsScreen.gikh:32 |
| `RectangleMark` (heat map) | HeatMapScreen.gikh:10 |
| `.value(_:_:)` with a String value (inferred) | TrendsScreen.gikh:73 (city name) |
| `.value(_:_:)` with a Double value (inferred) | TrendsScreen.gikh:72 (y), HeatMapScreen.gikh:14 |
| `.value(_:_:)` with a Date value (inferred) | TrendsScreen.gikh:72 (x) |
| `.value(_:_:unit:)` with a calendar unit | ComparisonScreen.gikh:19 (`.month`), ExplorerScreen.gikh:34 (`.day`) |
| `.value(_:_:)` with an Int value (inferred) | ConditionsScreen.gikh:33 |
| `foregroundStyle(by:)` | TrendsScreen.gikh:73, ComparisonScreen.gikh:20, ConditionsScreen.gikh:38, ExplorerScreen.gikh:37, HeatMapScreen.gikh:14 (continuous) |
| `symbol(by:)`, `symbolSize` | TrendsScreen.gikh:83, :84 |
| `position(by:)` (grouped bars) | ComparisonScreen.gikh:21 |
| Stacked vs grouped bars | ComparisonScreen.gikh:18 (`if layout == .grouped`) and :28 |
| `interpolationMethod` | TrendsScreen.gikh:74 (`.catmullRom`), :79 (`.monotone`) |
| `annotation` | TrendsScreen.gikh:33, :39 (with `overflowResolution`), ComparisonScreen.gikh:23, HeatMapScreen.gikh:15 |
| `chartXAxis`, `AxisMarks`, `AxisValueLabel`, `AxisGridLine`, `AxisTick` | TrendsScreen.gikh:48-54, ComparisonScreen.gikh:35, HeatMapScreen.gikh:22 |
| `chartYAxis` (custom label closure with `AxisValue.as`) | ComparisonScreen.gikh:40-49, TrendsScreen.gikh:55, ExplorerScreen.gikh:49 |
| `chartYAxisLabel` | TrendsScreen.gikh:61 |
| `chartLegend` | TrendsScreen.gikh:62 (position, alignment, spacing), ComparisonScreen.gikh:50 (`.visible`), ConditionsScreen.gikh:43, HeatMapScreen.gikh:27, ExplorerScreen.gikh:52 |
| `chartXScale`, `chartYScale` domains | TrendsScreen.gikh:45, :46 |
| `chartForegroundStyleScale` (domain and range) | Models.gikh:108, :112 (used at TrendsScreen.gikh:47, ComparisonScreen.gikh:34, ConditionsScreen.gikh:41, ExplorerScreen.gikh:45) |
| `chartForegroundStyleScale(range: Gradient)` | HeatMapScreen.gikh:21 |
| `chartXSelection` | TrendsScreen.gikh:44 |
| `chartAngleSelection` | ConditionsScreen.gikh:42 |
| `chartOverlay` with a gesture and the chart proxy (`plotFrame`, `value(atX:as:)`) | ExplorerScreen.gikh:53-65 |
| `chartScrollableAxes`, `chartXVisibleDomain`, `chartScrollPosition` | ExplorerScreen.gikh:46, :47, :48 |
| `chartBackground`, `chartPlotStyle` | ConditionsScreen.gikh:44, ComparisonScreen.gikh:51 |
| Picker switching chart kinds | TrendsScreen.gikh:11 (line, area, points), ComparisonScreen.gikh:10 (stacked, grouped), ConditionsScreen.gikh:22 (donut or pie, toggle) |
| Animation when data changes | `.animation(_:value:)` at TrendsScreen.gikh:63, ComparisonScreen.gikh:54-55, ConditionsScreen.gikh:53, HeatMapScreen.gikh:28, ExplorerScreen.gikh:67; `withAnimation` at WeatherChartsApp.gikh:47, `Binding.animation` at ConditionsScreen.gikh:22 |
| `@ChartContentBuilder` | TrendsScreen.gikh:67 |

Other language features: `@Observable` store WeatherStore.gikh:5; `Dictionary(grouping:by:)` WeatherStore.gikh:63 and :74; `reduce` Models.gikh:94 and ConditionsScreen.gikh:11; `sorted` WeatherStore.gikh:70; `map` WeatherStore.gikh:48; key paths Models.gikh:35 and WeatherStore.gikh:54; generic constrained protocol extension Models.gikh:5 and `Sequence` extension Models.gikh:91; `Calendar`/`Date` arithmetic Models.gikh:86-87 and WeatherStore.gikh:9; `.formatted(...)` Models.gikh:103 and ComparisonScreen.gikh:25; `NavigationSplitView` WeatherChartsApp.gikh:22; `enum` with `CaseIterable` Models.gikh:11; `Identifiable` structs Models.gikh:60-80.
