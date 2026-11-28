# Framework symbols used by the Mode A sources

Grouped by module. "Label" notation: `name(label:label:)`; `_` means no label. Every symbol that appears in `Sources/` is listed. Own declarations are not listed (see WORDS.md).

## Swift standard library

Types: `Bool`, `Int`, `Double`, `String`, `Void`, `Array`, `Hashable`, `Comparable`, `Identifiable`, `CaseIterable`, `KeyPath<Root, Value>`, `Optional` (through `T?` and `nil`).

Generic placeholders written in extensions: `Element` (of `Array`).

Properties: `String.isEmpty`; `Array.indices`; `RawRepresentable.rawValue`; `CaseIterable.allCases`; `Identifiable.id`; `Array.first(where:)` returns an optional.

Methods and free functions with labels:
- `Array.filter(_:)`, `Array.sorted(by:)` (trailing closure form `sorted { ... }`), `Array.first(where:)`, `Array.firstIndex(where:)`, `Array.removeAll(where:)` (trailing closure), `Array.append(_:)`, `Array.enumerated()`
- `min(_:_:)`, `max(_:_:)`
- `Double.formatted()` (Foundation; see below)
- `Bool.toggle()`
- `String` interpolation `"\(...)"`; subscript by key path `value[keyPath:]`

Language-level names used: `self`, `init`, `get`, `set`, `some`, `static`, `nil`, `true`, `false`, `@escaping`, `$0`.

Enum cases and statics: none beyond own.

Attributes: `@escaping`, `@MainActor` (Swift concurrency; stdlib attribute), `@main`, `@ViewBuilder` (SwiftUI).

## Foundation

Types: `UUID`. Module import: `import Foundation`.
Initializers: `UUID()`.
Methods: `String.localizedCaseInsensitiveContains(_:)`, `Double.formatted()`.
(`CGPoint`, `CGSize`, `CGRect` are CoreGraphics types re-exported through SwiftUI and are listed below.)

## Observation

Macros/attributes: `@Observable`.
Module import: `import Observation`.

## SwiftUI (includes the CoreGraphics types it re-exports)

Protocols and their requirements:
- `App`: `body: some Scene`; `@main`
- `Scene`
- `View`: `body: some View`
- `ViewModifier`: `body(content:)`, associated type `Content`
- `Shape`: `path(in:)`, `animatableData` (get/set)
- `Gesture` (used as `some Gesture`)
- `ShapeStyle` (indirectly through `.background`, `.fill`)

Property wrappers and macros: `@State`, `@Binding`, `@Environment` (both `@Environment(Type.self)` and `@Environment(\.dismiss)`), `@Bindable` (as a local declaration in `body`), `@GestureState`, `@Namespace`, `@ViewBuilder`, `@main`.
Wrapper accessors: `$name` projected bindings, `$name.animation()`, `State(initialValue:)`, `_draft` backing storage, `Binding` as a type.

Scene and app: `WindowGroup(_:content:)`, `.environment(_:)`, `.frame(minWidth:minHeight:)`.

Containers and views:
- `NavigationSplitView(sidebar:detail:)`, `NavigationStack(root:)` (trailing closure), `NavigationLink(value:label:)`, `List(selection:content:)`, `ScrollView`, `Form`, `Section(_:content:)`, `ForEach(_:id:content:)` (with a collection, with `id: \.self`, with `id: \.offset`, with `$binding` collection giving `$element`), `HStack(alignment:spacing:)`, `VStack(alignment:spacing:)`, `ZStack`, `Spacer`
- `Text(_:)`, `Label(_:systemImage:)`, `Image(systemName:)`, `Button(_:action:)`, `Button(_:systemImage:action:)`, `Button(_:systemImage:role:action:)`, `Toggle(_:isOn:)`, `Picker(_:selection:content:)`, `Slider(value:in:)`, `Slider(value:in:step:)`, `Slider(value:in:label:)`, `Stepper(_:value:in:)`, `TextField(_:text:)`, `TextField(_:text:axis:)`, `LabeledContent(_:content:)`, `ContentUnavailableView(_:systemImage:)`, `ToolbarItem(placement:content:)`
- Colors and gradients: `Color(hue:saturation:brightness:)`, `Color(white:)`, `Color.accentColor`, `Color.primary`, `Color.secondary`, `Color.green`, `.orange`, `.red`, `.yellow`, `.white`, `.black`, `.clear`, `Color.gradient`, `LinearGradient(colors:startPoint:endPoint:)`, `AngularGradient(colors:center:)`, `RadialGradient(colors:center:startRadius:endRadius:)`
- Shapes: `Circle()`, `Rectangle()`, `RoundedRectangle(cornerRadius:)`, `Capsule()`, `Path()`, `Path.move(to:)`, `Path.addQuadCurve(to:control:)`, `Path.closeSubpath()`, `StrokeStyle(lineWidth:lineCap:)`
- CoreGraphics types used in SwiftUI code: `CGPoint(x:y:)`, `CGSize(width:height:)`, `CGSize.zero`, `CGRect` with `.midX`, `.midY`, `.minY`, `.maxY`, `.width`
- Gestures: `DragGesture()` with `.updating(_:body:)`, `.onChanged(_:)`, `.onEnded(_:)`, values `.translation`; `MagnifyGesture()` with `.onChanged`, `.onEnded`, value `.magnification`; `LongPressGesture(minimumDuration:)` with `.onEnded`
- Animation support: `withAnimation(_:_:)`, `Animation` statics `.spring`, `.spring(duration:)`, `.easeInOut(duration:)`, `.snappy`; `Transition` statics `.scale`, `.opacity`, `.move(edge:)`, `.combined(with:)`; `Edge` case `.bottom`; `UnitPoint` statics `.top`, `.center`; `Namespace.ID` through `matchedGeometryEffect`; `SymbolEffect` static `.bounce`; `phaseAnimator(_:content:animation:)`

Modifiers with labels:
- Layout: `.padding(_:)`, `.padding(_:_:)` (edge set and length, as `.padding(.horizontal, 10)`), `.frame(width:height:)`, `.frame(minWidth:minHeight:)`, `.frame(maxWidth:maxHeight:)`, `.frame(maxWidth:alignment:)`, `.offset(_:)`, `.offset(x:y:)`, `.safeAreaInset(edge:content:)`, `.clipped()`, `.contentShape(_:)`
- Appearance: `.font(_:)`, `Font` statics `.largeTitle`, `.title2`, `.headline`, `.caption`, `.system(size:)`, `.bold()`, `.weight(_:)`, `Font.Weight.semibold`; `.foregroundStyle(_:)`, `ShapeStyle` statics `.secondary`, `.yellow`, `.white`; `.background(_:)`, `.background(_:in:)`, `ShapeStyle.background`, `ShapeStyle.bar`; `.overlay(_:)`, `.shadow(radius:)`, `.shadow(color:radius:x:y:)`, `.opacity(_:)`, `.clipShape(_:)`, `.fill(_:)`, `.stroke(_:lineWidth:)`, `.stroke(_:style:)`, `.strokeBorder(_:lineWidth:)`, `.trim(from:to:)`, `.monospacedDigit()`, `.rotationEffect(_:)`, `Angle.degrees(_:)`, `.scaleEffect(_:)`, `.symbolEffect(_:value:)`
- Alignment and layout enums: `.leading`, `.trailing`, `.top`, `.infinity` (`CGFloat.infinity`), `.horizontal`, `.vertical` (`Axis`, `Edge.Set`), `.round` (`CGLineCap`), `.grouped` (`FormStyle`), `.plain` (`ButtonStyle`)
- Behavior: `.sheet(item:content:)`, `.toolbar(content:)`, `.navigationTitle(_:)`, `.navigationDestination(for:destination:)`, `.searchable(text:prompt:)`, `.contextMenu(menuItems:)`, `.keyboardShortcut(_:)`, `.disabled(_:)`, `.labelsHidden()`, `.buttonStyle(_:)`, `.formStyle(_:)`, `.tag(_:)`, `.id(_:)`, `.onChange(of:_:)` (zero-parameter closure form), `.onTapGesture(perform:)`, `.gesture(_:)`, `.animation(_:value:)`, `.transition(_:)`, `.matchedGeometryEffect(id:in:)`, `.environment(_:)`, `Binding.animation(_:)`
- Toolbar and button roles: `ToolbarItemPlacement` cases `.cancellationAction`, `.confirmationAction`; `ButtonRole.destructive`; `KeyEquivalent` literal `"n"` (string literal converted for `.keyboardShortcut`)
- Environment keys: `EnvironmentValues.dismiss` (key path `\.dismiss`), `DismissAction.callAsFunction()` (called as `dismiss()`)
- Other: `Gesture` value `value.translation`, `value.magnification`; closure parameter names are own.

SF Symbol name strings (stay as literals): `star`, `star.fill`, `trash`, `paintpalette`, `plus`, `plus.circle`, `pencil`, `fork.knife`, `leaf`, `flame`, `bolt`, `basket`, `list.number`, `carrot`.

## Count check

All files in `Sources/` import only `SwiftUI`, `Foundation`, `Observation`.
