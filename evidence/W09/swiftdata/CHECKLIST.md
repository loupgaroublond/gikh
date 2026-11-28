# W09d.1 Checklist: API area to source location

| API area | Where it is exercised |
|---|---|
| `@Model` | Sources/Models.swift:25 (`Author`), :37 (`Tag`), :46 (`Book`) |
| Relationships, to-many with delete rule and inverse | Sources/Models.swift:29 (`@Relationship(deleteRule: .cascade, inverse: \Book.author)`), :56 (`@Relationship(deleteRule: .nullify, inverse: \Tag.books)`) |
| Relationship, to-one | Sources/Models.swift:55 (`Book.author: Author?`), assigned at Sources/SampleData.swift:37 |
| Relationship, many-to-many | Sources/Models.swift:56 (`Book.tags`) with `Tag.books` at :40 |
| `@Attribute(.unique)` | Sources/Models.swift:27 (`Author.name`), :39 (`Tag.name`) |
| `@Transient` | Sources/Models.swift:30 (`Author.isHighlighted`) |
| Enum stored as a `Codable` property | Sources/Models.swift:4 (`ReadingStatus: Codable`), stored at :52 (`Book.status`) |
| `Schema`, `ModelConfiguration`, `ModelContainer(for:configurations:)` | Sources/LibraryStore.swift:34, :35, :37 (in-memory switch: `--in-memory` or `LIBRARY_IN_MEMORY`, :28) |
| `.modelContainer(_:)` | Sources/LibraryApp.swift:15 |
| `@Environment(\.modelContext)` | Sources/ContentView.swift:5, Sources/BookListView.swift:5, Sources/BookDetailView.swift:21, Sources/BookEditorView.swift:5, Sources/SummaryView.swift:5 |
| `ModelContext.insert` | Sources/ContentView.swift:73, Sources/SampleData.swift:36 |
| `ModelContext.delete` | Sources/BookDetailView.swift:67, Sources/BookEditorView.swift:71, Sources/LibraryStore.swift:56 (generic `deleteAll`) |
| `ModelContext.save` | Sources/BookDetailView.swift:69, Sources/BookEditorView.swift:79, Sources/LibraryStore.swift:47 |
| `ModelContext.rollback` | Sources/BookEditorView.swift:73 |
| `ModelContext.fetch` | Sources/LibraryStore.swift:22 |
| `ModelContext.fetchCount` | Sources/LibraryStore.swift:20, :21, :45 |
| Undo through `modelContext.undoManager` | Sources/ContentView.swift:6 (`@Environment(\.undoManager)`), :65 |
| `@Query` with `sort:` (key path) | Sources/ContentView.swift:7, Sources/BookEditorView.swift:7, :8 |
| `@Query` with `filter:` and `sort:` built in an initializer (dynamic query from the search string) | Sources/BookListView.swift:6, :11 (`Query(filter:sort:)`), predicate built at Sources/LibraryFilter.swift:23 |
| `@Query` with a `#Predicate` on the model identifier | Sources/BookDetailView.swift:5, :8 |
| `#Predicate` | Sources/LibraryFilter.swift:27, :33, :37, :42 (string search, optional chaining, comparison, `contains` on a to-many relationship), Sources/LibraryStore.swift:12, :15, Sources/BookDetailView.swift:8 |
| `FetchDescriptor` with `predicate:`, `sortBy:`, `fetchLimit` | Sources/LibraryStore.swift:11 (predicate), :14 (predicate and `sortBy:`), :18 (`fetchLimit`) |
| `FetchDescriptor` with no arguments | Sources/LibraryStore.swift:20, :45 |
| `SortDescriptor` (key path, `order:`) | Sources/LibraryFilter.swift:61, :62, Sources/LibraryStore.swift:16, Sources/BookListView.swift:11 |
| `@Bindable` editing | Sources/BookEditorView.swift:9 |
| Sample-data seeding | Sources/LibraryStore.swift:43 (`seedIfNeeded`), Sources/SampleData.swift:21 (`insertAll`) |

Other requested features: `NavigationSplitView` Sources/ContentView.swift:15; `List` with selection :16 and Sources/BookListView.swift:20; `searchable` ContentView.swift:46; `toolbar` (`ToolbarItemGroup`) :48 and Sources/BookDetailView.swift:47; `sheet` ContentView.swift:58, :61, BookDetailView.swift:56; `ContentUnavailableView` ContentView.swift:42, BookListView.swift:18, BookDetailView.swift:15; `Form` Sources/BookEditorView.swift:13, Sources/BookDetailView.swift:28; `TextField`, `Picker`, `DatePicker`, `Stepper`, `Toggle` in Sources/BookEditorView.swift:15-33; `confirmationDialog` BookDetailView.swift:59 (no `alert`; errors show as in-form text); `do`/`catch` Sources/LibraryStore.swift:36, Sources/BookEditorView.swift:78; enums Sources/LibraryFilter.swift:4, :47; extensions Sources/Models.swift:69, :80; generics Sources/LibraryStore.swift:54 and Models.swift:80; key paths `\.pageCount` Models.swift:82, `\.name` BookDetailView.swift:42; string interpolation and formatting Models.swift:72-76, BookListView.swift:31, BookDetailView.swift:39 (`formatted(date:time:)`).
