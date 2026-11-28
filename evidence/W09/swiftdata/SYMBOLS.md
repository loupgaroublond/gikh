# Framework symbols used by the sources

Grouped by module. Labels are written as in the source. "(on X)" names the type a member is used on.

## Swift standard library

Types and protocols: `String`, `Int`, `Bool`, `Array`, `Dictionary`, `Optional` (`Author?`, `Author?.none`, `Author?.some(_:)`), `Void`, `Error`, `Hashable`, `Identifiable` (`id` requirement implemented), `CaseIterable` (`allCases`), `Codable`, `RawRepresentable` (`String` raw values, `rawValue`), `IndexSet` (Foundation, for `onDelete`).
Functions: `print(_:)`, `fatalError(_:)`.
Methods: (on `Array`) `map(_:)`, `reduce(_:_:)` with `+`, `sorted()`, `joined(separator:)`, `append(_:)`, `removeAll(where:)`, `contains(where:)` and `contains(_:)` trailing-closure form, `first`, `isEmpty`, `count`; (on `Dictionary`) subscript get and set; (on `String`) `isEmpty`, `trimmingCharacters(in:)` (Foundation); (on `Range`) `1...5000`, `0...5`, `3...6` ranges.
Properties: `count`, `isEmpty`, `first`, `localizedDescription` (on `Error`, Foundation).
Operators and literals: `==`, `>=`, `>`, `&&`, `||`, `??`, `?:`, `...`, `+`, string interpolation, key paths `\.name`, `\.pageCount`, `\Book.title`, `\Author.name`, `\Tag.name`, `\Book.pageCount`, `\Book.rating`, `\Book.author`, `\Tag.books`.
Attributes and keywords with library meaning: `@main`, `@MainActor`, `some View`, `throws`, `try`, `do`/`catch`, `guard`.

## Foundation

Types: `Date`, `DateComponents` (init `calendar:year:month:day:`, property `date`), `Calendar` (`.current`), `ProcessInfo` (`processInfo`, `arguments`, `environment`), `CharacterSet` (`.whitespaces`, as `trimmingCharacters(in: .whitespaces)`), `PersistentIdentifier` (SwiftData).
Methods and properties: `Date.formatted(_:)`, `Date.formatted(date:time:)` with `.long`, `.omitted`, `.dateTime.year()` (`Date.FormatStyle`), `Int.formatted()`, `Date.now`, `String.localizedStandardContains(_:)`, `String.trimmingCharacters(in:)`.
Protocols: `Predicate` (type `Predicate<Book>`), `SortDescriptor` (SwiftData uses Foundation's), `KeyPath`.
Macro: `#Predicate<Book> { ... }` (Foundation).

## SwiftUI

Protocols and scene types: `App` (`body`), `Scene`, `View` (`body`), `WindowGroup` (`init(_:content:)` with a title), `Binding` (`init(get:set:)`, `wrappedValue`), .
Views: `NavigationSplitView` (`sidebar`/`content`/`detail` trailing closures), `List` (`init(selection:content:)`), `Section` (`init(_:content:)`), `ForEach` (`init(_:content:)` over `Identifiable`), `Label` (`init(_:systemImage:)`), `Text` (`init(_:)`), `HStack`, `VStack` (`alignment:`, `spacing:`), `Spacer`, `Image` (`init(systemName:)`), `Group`, `Form`, `TextField` (`init(_:text:)`, `init(_:text:axis:)`), `Picker` (`init(_:selection:content:)`), `DatePicker` (`init(_:selection:displayedComponents:)`), `Stepper` (`init(_:value:in:step:)`, `init(_:value:in:)`), `Toggle` (`init(_:isOn:)`), `Button` (`init(_:action:)`, `init(_:systemImage:action:)`, `init(_:role:action:)`, `init(_:systemImage:role:action:)`), `LabeledContent` (`init(_:value:)`), `ProgressView`, `Divider`, `ContentUnavailableView` (`init(_:systemImage:)`, `init(_:systemImage:description:)`, static `search`), `ToolbarItem` (`placement:`), `ToolbarItemGroup`.
Modifiers: `navigationSplitViewColumnWidth(min:ideal:)`, `navigationTitle(_:)`, `searchable(text:prompt:)`, `toolbar(content:)`, `sheet(item:content:)`, `sheet(isPresented:content:)`, `confirmationDialog(_:isPresented:titleVisibility:actions:)` (message closure not used), `onAppear(perform:)`, `onDelete(perform:)`, `task(_:)`, `tag(_:)`, `badge(_:)`, `font(_:)`, `foregroundStyle(_:)`, `padding(_:)`, `frame(width:)`, `frame(minWidth:minHeight:)`, `frame(maxWidth:alignment:)`, `lineLimit(_:)`, `formStyle(_:)`, `keyboardShortcut(_:)`, `safeAreaInset(edge:content:)`, `disabled(_:)`.
Property wrappers: `@State`, `@Binding`, `@Environment` (key paths `\.modelContext`, `\.undoManager`, `\.dismiss`), `@Bindable` (Observation, used through SwiftUI), `$` projected values.
Enum cases and static members: `.destructive`, `.cancel` (`ButtonRole`), `.cancellationAction`, `.confirmationAction` (`ToolbarItemPlacement`), `.date` (`DatePickerComponents`), `.vertical` (`Axis`), `.leading` (`HorizontalAlignment`), `.trailing` (`Alignment`), `.visible` (`Visibility`), `.grouped` (`FormStyle`), `.defaultAction` (`KeyboardShortcut`), `.bottom` (`Edge`), `.secondary`, `.red`, `.yellow` (`ShapeStyle` / `Color`), `.largeTitle`, `.title`, `.headline`, `.subheadline`, `.caption`, `.bold()` (`Font`).
Environment values: `modelContext` (SwiftData), `undoManager`, `dismiss` (`DismissAction`, `callAsFunction`).
Protocol requirements implemented: `App.body`, `View.body`, `Identifiable.id`.

## SwiftData

Macros and attributes: `@Model`, `@Attribute(.unique)`, `@Relationship(deleteRule:inverse:)`, `@Transient`, `@Query`.
Types: `ModelContainer` (`init(for:configurations:)`, `mainContext`), `ModelConfiguration` (`init(_:schema:isStoredInMemoryOnly:)`), `Schema` (`init(_:)` with model types), `ModelContext` (`insert(_:)`, `delete(_:)`, `save()`, `rollback()`, `fetch(_:)`, `fetchCount(_:)`, `undoManager`), `FetchDescriptor` (`init()`, `init(predicate:sortBy:)`, `fetchLimit`), `Query` (`init(filter:sort:)` with `[SortDescriptor<Book>]`, `init(sort:)` with a key path as property wrapper argument `@Query(sort: \Tag.name)`, `@Query(filter:sort:)` via assignment `_books = Query(...)`), `SortDescriptor` (`init(_:)` and `init(_:order:)` with `.reverse`), `SortOrder` (`.reverse`), `PersistentModel` (generic constraint), `PersistentIdentifier`, `PersistentModel.persistentModelID`.
Enum cases: `.unique` (`Schema.Attribute.Option`), `.cascade`, `.nullify` (`Schema.Relationship.DeleteRule`).
Environment key path: `\.modelContext`.
View modifier: `modelContainer(_:)`.
Macro: `#Predicate` (Foundation, expanded with SwiftData model types), with `localizedStandardContains(_:)`, optional chaining, `contains(where:)` on a to-many relationship, `persistentModelID` comparison.

## Observation

`@Bindable` (property wrapper, `$book.title` projections), the `@Observable` machinery that `@Model` conforms to (`Observable`), not named in the sources directly.
