# Framework symbols used by the sources

Grouped by module. Labels are written as in the source. "(on X)" names the type a member is used on.

## Swift standard library

### Types and protocols
`Int`, `Double`, `Bool`, `String`, `Array`, `Dictionary`, `Set`, `Optional`, `ClosedRange`, `KeyPath`, `Equatable`, `Hashable`, `Identifiable`, `CaseIterable`, `RawRepresentable` (via `String` raw values), `Sequence`. Generic requirement `AllCases.Index == Int`.

### Functions
`min(_:_:)`, `max(_:_:)`, `sin(_:)` (Foundation on this platform; listed here for the wrapper).

### Initializers
`Set(_:)`, `Dictionary(grouping:by:)` (both the trailing-closure and the key path form), `ClosedRange` through `...`.

### Methods
On `Sequence`/`Array`: `map(_:)`, `filter(_:)`, `reduce(_:_:)`, `sorted(by:)` (trailing closure), `min()`, `max()`, `flatMap` on `Optional`, `map` on `Optional`, `first(where:)` (trailing closure), `firstIndex(of:)`.
On `Dictionary`: `mapValues(_:)`, subscript with `default:`.
On `Set`: `insert(_:)`, `remove(_:)`, `contains(_:)`.
On `String`: `capitalized` is Foundation; `lowercased()`.
On `Double`: `rounded(_:)`.
On `CaseIterable`: `allCases`.

### Properties
`count`, `rawValue`, on tuples comparison `<`; on `Double`: `.pi`; on `FloatingPointRoundingRule`: `.down`, `.up`.

### Operators
`+`, `-`, `*`, `/`, `<`, `>`, `==`, `??`, `...`, `..<`, `+=`, ternary `?:`, key path literals `\.name`, `\.temperature`, `\.rainfall`, `\.sunshineHours`, `\.condition`, `\.count`, `\.title`, `\.color`.

### Attributes and compiler features
`@main`, `@MainActor`, `private(set)`, `@ViewBuilder`, `@ChartContentBuilder` (Charts), result-builder `if`/`if let`/`switch`/`else`, `where` clauses in extensions, `some` opaque return types, shorthand `if let selectedDate`, string interpolation, `$0`/`$1`.

## Foundation

### Types
`Date`, `Calendar`, `DateComponents`.

### Initializers
`DateComponents(year:month:day:)`.

### Members
`Date.now`, `Calendar.current`, `Calendar.date(from:)`, `Calendar.date(byAdding:value:to:)`, `Calendar.dateInterval(of:for:)`, `DateInterval.start`, `Calendar.isDate(_:inSameDayAs:)`, `Calendar.Component` cases `.day`, `.month`, `String.capitalized`, `Date.formatted(date:time:)` with `.abbreviated` and `.omitted`, `Double.formatted(_:)` with `.number.precision(.fractionLength(_:))`, `Date.FormatStyle`: `.dateTime.month(.abbreviated)`, `.dateTime.month(.wide)`, `Date.timeIntervalSince1970`, `FormatStyle` precision `.fractionLength(_:)`, `sin(_:)`.

## Observation
`@Observable` (macro), `Observation` import.

## SwiftUI

### Types
`App`, `Scene`, `WindowGroup`, `View`, `NavigationSplitView`, `List`, `Label`, `Picker`, `Toggle`, `Text`, `Button`, `VStack`, `HStack`, `ForEach`, `Color`, `Gradient`, `Binding`, `GeometryReader`, `Rectangle`, `RoundedRectangle`, `StrokeStyle`, `SpatialTapGesture`, `ToolbarItemGroup`, `Animation`, `Edge`, `Material`.

### Initializers
`WindowGroup(_:content:)`, `NavigationSplitView(sidebar:detail:)`, `List(_:selection:rowContent:)`, `Label(_:systemImage:)`, `Picker(_:selection:content:)`, `Toggle(_:isOn:)`, `Button(_:systemImage:action:)`, `VStack(alignment:spacing:)`, `HStack(alignment:spacing:)`, `ForEach(_:content:)`, `Binding(get:set:)`, `Gradient(colors:)`, `StrokeStyle(lineWidth:dash:)`, `RoundedRectangle(cornerRadius:)`, `GeometryReader`, `Text(_:)`.

### Modifiers and methods (on View)
`.frame(minWidth:minHeight:)`, `.frame(maxWidth:)`, `.frame(maxWidth:alignment:)`, `.frame(minHeight:)`, `.frame(minWidth:)`, `.padding()`, `.environment(_:)`, `.navigationTitle(_:)`, `.navigationSplitViewColumnWidth(min:ideal:)`, `.safeAreaInset(edge:content:)`, `.toolbar(content:)`, `.tag(_:)`, `.pickerStyle(_:)`, `.toggleStyle(_:)`, `.font(_:)`, `.foregroundStyle(_:)`, `.fontWeight(_:)`, `.background(_:)`, `.background(_:in:)`, `.opacity(_:)`, `.fill(_:)`, `.contentShape(_:)`, `.gesture(_:)`, `.animation(_:value:)`, `withAnimation(_:_:)`, `Binding.animation(_:)`, `.onEnded(_:)` (on `SpatialTapGesture`).

### Properties, static members, enum cases
`Color.blue`, `.orange`, `.purple`, `.green`, `.yellow`, `.gray`, `.indigo`, `.red`, `.white`, `.clear`, `.secondary`, `.primary`, `.regularMaterial`, `Font`: `.caption`, `.caption2`, `.headline`, `.title2`, `.largeTitle`, `.bold()`, `Font.Weight`: `.bold`, `.regular`, `PickerStyle`: `.segmented`, `.menu`, `ToggleStyle`: `.switch`, `Animation`: `.easeInOut(duration:)`, `.snappy`, `Edge`: `.bottom`, `.top` (via `edge:`), `Alignment`: `.leading`, `.center`, `CGFloat.infinity`, `Binding.wrappedValue`, `SpatialTapGesture.Value.location`, `GeometryProxy` subscript with an `Anchor<CGRect>`, `CGRect.origin`, `CGPoint.x`.

### Property wrappers and macros
`@State`, `@Environment(_:)` with `WeatherStore.self`, `@Bindable`, `$` projected values (`$store.metric`, `$city`, `$kind`).

### Protocol requirements implemented
`App.body`, `View.body`, `Identifiable.id`.

## Charts

### Types
`Chart`, `ChartContent`, `ChartContentBuilder`, `ChartProxy`, `BarMark`, `LineMark`, `PointMark`, `AreaMark`, `RuleMark`, `SectorMark`, `RectangleMark`, `PlottableValue`, `AxisMarks`, `AxisValueLabel`, `AxisGridLine`, `AxisTick`, `AxisValue`, `AnnotationPosition`, `AnnotationOverflowResolution`.

### Initializers
`Chart(content:)`, `Chart(_:content:)`, `BarMark(x:y:)`, `LineMark(x:y:)`, `PointMark(x:y:)`, `AreaMark(x:y:stacking:)`, `RuleMark(x:)`, `RuleMark(y:)`, `SectorMark(angle:innerRadius:angularInset:)`, `RectangleMark(x:y:)`, `AxisMarks(values:content:)`, `AxisMarks(position:content:)`, `AxisMarks(position:)`, `AxisMarks(content:)`, `AxisValueLabel(format:)`, `AxisValueLabel(format:centered:)`, `AxisValueLabel()`, `AxisValueLabel(content:)`, `AxisGridLine()`, `AxisTick()`, `AnnotationOverflowResolution(x:y:)` (via `.init(x:y:)`).

### Static members and factories
`PlottableValue.value(_:_:)`, `.value(_:_:unit:)`, `AxisMarkValues.stride(by:)`, `MarkDimension.ratio(_:)`, `MarkStackingMethod.unstacked`, `InterpolationMethod.catmullRom`, `.monotone`, `AnnotationOverflowResolution.Strategy.fit(to:)`, `.disabled`, `.chart` (as `.fit(to: .chart)`), `AnnotationPosition.top`, `.overlay`, `AxisMarkPosition.leading`, `.trailing`, `Visibility.visible`, `Axis.Set`: `.horizontal`.

### Mark modifiers (on ChartContent)
`.foregroundStyle(_:)`, `.foregroundStyle(by:)`, `.symbol(by:)`, `.symbolSize(_:)`, `.position(by:)`, `.interpolationMethod(_:)`, `.annotation(position:alignment:content:)`, `.annotation(position:overflowResolution:content:)`, `.annotation(position:content:)`, `.lineStyle(_:)`, `.cornerRadius(_:)`, `.opacity(_:)`.

### Chart modifiers (on View)
`.chartXAxis(content:)`, `.chartYAxis(content:)`, `.chartYAxisLabel(_:)`, `.chartLegend(position:alignment:spacing:)`, `.chartLegend(position:)`, `.chartLegend(_:)`, `.chartXScale(domain:)`, `.chartYScale(domain:)`, `.chartForegroundStyleScale(domain:range:)`, `.chartForegroundStyleScale(range:)`, `.chartXSelection(value:)`, `.chartAngleSelection(value:)`, `.chartOverlay(content:)`, `.chartBackground(content:)`, `.chartPlotStyle(content:)`, `.chartScrollableAxes(_:)`, `.chartXVisibleDomain(length:)`, `.chartScrollPosition(x:)`.

### Properties and methods on proxies and values
`ChartProxy.plotFrame`, `ChartProxy.value(atX:as:)`, `AxisValue.as(_:)`.

### Protocol requirements implemented
None; `@ChartContentBuilder` is applied to a function.
