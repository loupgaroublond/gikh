# W09d.1 Checklist: API area to source location

| API area | Where it is exercised |
|---|---|
| `@Model` | Models.gikh:25 (`Author`), :37 (`Tag`), :46 (`Book`) |
| Relationships, to-many with delete rule and inverse | Models.gikh:29 (`@Relationship(deleteRule: .cascade, inverse: \Book.author)`), :56 (`@Relationship(deleteRule: .nullify, inverse: \Tag.books)`) |
| Relationship, to-one | Models.gikh:55 (`Book.author: Author?`), assigned at SampleData.gikh:37 |
| Relationship, many-to-many | Models.gikh:56 (`Book.tags`) with `Tag.books` at :40 |
| `@Attribute(.unique)` | Models.gikh:27 (`Author.name`), :39 (`Tag.name`) |
| `@Transient` | Models.gikh:30 (`Author.isHighlighted`) |
| Enum stored as a `Codable` property | Models.gikh:4 (`ReadingStatus: Codable`), stored at :52 (`Book.status`) |
| `Schema`, `ModelConfiguration`, `ModelContainer(for:configurations:)` | LibraryStore.gikh:34, :35, :37 (in-memory switch: `--in-memory` or `LIBRARY_IN_MEMORY`, :30) |
| `.modelContainer(_:)` | LibraryApp.gikh:16 |
| `@Environment(\.modelContext)` | ContentView.gikh:5, BookListView.gikh:5, BookDetailView.gikh:21, BookEditorView.gikh:5, SummaryView.gikh:5 |
| `ModelContext.insert` | ContentView.gikh:73, SampleData.gikh:36 |
| `ModelContext.delete` | BookDetailView.gikh:67, BookEditorView.gikh:71, LibraryStore.gikh:54 (generic `deleteAll`) |
| `ModelContext.save` | BookDetailView.gikh:69, BookEditorView.gikh:79, LibraryStore.gikh:47 |
| `ModelContext.rollback` | BookEditorView.gikh:73 |
| `ModelContext.fetch` | LibraryStore.gikh:22 |
| `ModelContext.fetchCount` | LibraryStore.gikh:20, :21, :45 |
| Undo through `modelContext.undoManager` | ContentView.gikh:6 (`@Environment(\.undoManager)`), :65 |
| `@Query` with `sort:` (key path) | ContentView.gikh:7, BookEditorView.gikh:7, :8 |
| `@Query` with `filter:` and `sort:` built in an initializer (dynamic query from the search string) | BookListView.gikh:6, :11 (`Query(filter:sort:)`), predicate built at LibraryFilter.gikh:23 |
| `@Query` with a `#Predicate` on the model identifier | BookDetailView.gikh:5, :8 |
| `#Predicate` | LibraryFilter.gikh:27, :33, :37, :43 (string search, optional chaining, comparison, `contains` on a to-many relationship), LibraryStore.gikh:12, :15, BookDetailView.gikh:8 |
| `FetchDescriptor` with `predicate:`, `sortBy:`, `fetchLimit` | LibraryStore.gikh:11 (predicate), :14 (predicate and `sortBy:`), :18 (`fetchLimit`) |
| `FetchDescriptor` with no arguments | LibraryStore.gikh:20, :45 |
| `SortDescriptor` (key path, `order:`) | LibraryFilter.gikh:61, :62, LibraryStore.gikh:16, BookListView.gikh:11 |
| `@Bindable` editing | BookEditorView.gikh:9 |
| Sample-data seeding | LibraryStore.gikh:43 (`seedIfNeeded`), SampleData.gikh:21 (`insertAll`) |

Other requested features: `NavigationSplitView` ContentView.gikh:15; `List` with selection :16 and BookListView.gikh:20; `searchable` ContentView.gikh:46; `toolbar` (`ToolbarItemGroup`) :48 and BookDetailView.gikh:47; `sheet` ContentView.gikh:58, :61, BookDetailView.gikh:56; `ContentUnavailableView` ContentView.gikh:42, BookListView.gikh:18, BookDetailView.gikh:15; `Form` BookEditorView.gikh:13, BookDetailView.gikh:28; `TextField`, `Picker`, `DatePicker`, `Stepper`, `Toggle` in BookEditorView.gikh:15-33; `confirmationDialog` BookDetailView.gikh:59 (no `alert`; errors show as in-form text); `do`/`catch` LibraryStore.gikh:36, BookEditorView.gikh:78; enums LibraryFilter.gikh:4, :47; extensions Models.gikh:69, :80; generics LibraryStore.gikh:54 and Models.gikh:80; key paths `\.pageCount` Models.gikh:82, `\.name` BookDetailView.gikh:42; string interpolation and formatting Models.gikh:72-76, BookListView.gikh:31, BookDetailView.gikh:39 (`formatted(date:time:)`).
