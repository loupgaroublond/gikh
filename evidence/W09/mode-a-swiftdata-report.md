# W09d Mode A report: SwiftData app "Library"

Location: `.mode-a/swiftdata/` (gitignored). A library of books with authors and tags.

## What the app does

A three-column macOS window (`NavigationSplitView`): sidebar (All Books, Favorites, Long Books, and one row per tag with a count badge), a book list, and a book detail form. Search filters the list through a dynamic `@Query` rebuilt in the list view's initializer. A toolbar offers sort order, a summary sheet (counts and top-rated books through `FetchDescriptor`), and new book. Books are edited in a sheet (`@Bindable`, `Form`, `Picker`, `DatePicker`, `Stepper`, tag toggles), deleted through a confirmation dialog, and undo works through `modelContext.undoManager`. First launch seeds 5 books, 4 authors, 5 tags. `--in-memory` or `LIBRARY_IN_MEMORY` selects an in-memory store; otherwise the default app-support store is used.

Models: `Author` (unique name, cascade to books, a `@Transient` property), `Tag` (unique name), `Book` (to-one author, many-to-many tags with nullify, stored `Codable` enum `ReadingStatus`).

## Files (lines of Swift, 599 in total)

| File | Lines |
|---|---|
| Sources/Models.swift | 84 |
| Sources/LibraryStore.swift | 58 |
| Sources/LibraryFilter.swift | 65 |
| Sources/SampleData.swift | 45 |
| Sources/LibraryApp.swift | 18 |
| Sources/ContentView.swift | 76 |
| Sources/BookListView.swift | 55 |
| Sources/BookDetailView.swift | 74 |
| Sources/BookEditorView.swift | 85 |
| Sources/SummaryView.swift | 39 |

Also: `project.yml`, `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`, `SCREENS.md` (all in `.mode-a/swiftdata/`).

## Build

```
cd .mode-a/swiftdata
xcodegen generate
xcodebuild -scheme Library -configuration Debug -destination "platform=macOS" -derivedDataPath .build/dd build
```

Swift 6 language mode, `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES`, ad-hoc signing, deployment target macOS 27.0. Final lines: `** BUILD SUCCEEDED **`. Zero compiler warnings; the only line matching "warning" in the log is the Xcode tool message "appintentsmetadataprocessor: Metadata extraction skipped, no AppIntents.framework dependency found", which is not a compiler diagnostic. xcodebuild also prints unrelated DVT/CoreSimulator plug-in errors on this machine; they do not affect the build.

App: `/Users/yankee/Documents/Projects/gikh/.mode-a/swiftdata/.build/dd/Build/Products/Debug/Library.app`

## Not launched

The app was NOT launched and no screenshots were taken, as instructed. Runtime behaviour is therefore unverified.

## Uncertainties

- Runtime only: `#Predicate` with `book.tags.contains { ... }`, optional chaining on `book.author?.name`, and `persistentModelID == bookID` all compile but SwiftData can still fail at fetch time for unsupported predicate shapes. Enum comparisons were deliberately kept out of predicates.
- `ReadingStatus` as a `Codable` enum property in `@Model` is fine to compile; its status is only read in memory.
- `Author.name` and `Tag.name` are unique, so inserting a duplicate upserts. Seeding creates each author and tag once, which avoids the upsert.
- The delete of a new, unsaved book on Cancel and `rollback()` on cancelling an edit assume autosave has not already persisted the change (SwiftData autosaves on its own schedule).
- The 350 to 600 line limit is met by `wc -l` (599) only after trimming: there is no author editor and no alert, errors appear as in-form text. The sidebar has no authors section.
- Identifiers use `index`, `id`, `isOn`, `rowFilter`, `ID` only as real words or the permitted acronym; `bookID`, `selectedBookID` use `ID`. `$0` is never used. The `id` property implements `Identifiable`, not a new name.
- `"Library"` store name, bundle id `org.gikh.example.Library`.

VERDICT: BUILT, NOT LAUNCHED
