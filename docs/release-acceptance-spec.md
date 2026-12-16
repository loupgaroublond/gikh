# Acceptance spec: five Gikh programs

You are given this spec and INSTALL.md. Build five programs in Yiddish with Gikh: you write each one as English Swift, convert it to Yiddish with `gikh to-yiddish`, and build the result with XcodeGen and Xcode. This spec says what each program must do. It does not say how to write it; design the code yourself. Every program is macOS only.

## Rules for every program

- Deployment target: macOS 27.
- Each program is its own directory in the working directory, named exactly `cli`, `recipes`, `charts`, `library`, `viewer`.
- Each directory has a `project.yml` for XcodeGen. It builds with `xcodegen generate` and then `xcodebuild`, as INSTALL.md shows. The `cli` target type is `tool`; the other four are `application`.
- Source files are `.gikh` files only. No `.swift` sources are kept in a program directory. Keep English drafts outside the five directories, or delete them after conversion.
- Produce the `.gikh` files with `gikh to-yiddish`, and keep them in `gikh fmt` form. Do not hand-write Yiddish source from scratch.
- If `gikh to-yiddish --project` writes a project dictionary file, keep it in the program directory.
- Use as few English names as possible in the `.gikh` files. Prefer names made of common words that translate cleanly. Keep English names only where INSTALL.md's troubleshooting section says they must stay.
- All visible UI text (labels, titles, buttons, placeholders, messages) and all CLI output text is Yiddish, written by you. Do not leave English words in visible text. SF Symbol names may stay English.
- Warnings-as-errors is not required. Each program must build with no errors.
- Built products: each GUI program produces a `.app`; the CLI produces an executable.
- Every program must also launch and run (GUI apps open a window and do not crash; the CLI runs its commands).
- Work only in this working directory and with what INSTALL.md installs. Do not look for Gikh's source repository or its example programs on this machine; implement from this spec.

## 1. cli

A text-processing command-line tool built with Swift ArgumentParser, used through Gikh's wrapper module for it (INSTALL.md §5); do not add swift-argument-parser as a separate package. The command-line interface below is exact: command names and option names are in English, because the user types them. Everything the tool prints, including help text and error messages, is Yiddish, except where a format below says otherwise. Help output uses ArgumentParser's standard layout. The tool name is yours.

The tool has six subcommands and prints help for the tool and for every subcommand. Each subcommand has a one-line Yiddish abstract. Subcommands are async.

### count
`count <files>... [--top N | -t N] [--json]`
- For each file read as UTF-8 text, compute: line count (a final empty piece after a trailing newline is not a line), word count, character count (Swift `Character`s), longest word (the first word of maximal length; empty if there are no words), and the most frequent words.
- A word is a maximal run of letters, digits and apostrophes. Words are lowercased for frequency counting. The longest word keeps its original case.
- Frequent words are sorted by count descending, then alphabetically; only the first N are kept (`--top`, default 3).
- Text output, per file: a line with the file's base name, then its line, word and character counts, in that order. Then a line with the longest word. Then one indented line per frequent word, giving the word and its count. Labels and wording are yours (Yiddish).
- `--json` prints one pretty-printed JSON array with sorted keys, one element per file. Each element has the file's base name and a statistics object holding the line count, word count, character count, longest word and a list of the frequent words (each with its word and count). The JSON key names are Yiddish (yours), and must be the same ones `total` reads.

### replace
`replace <search> <replacement> <file> [--expression] [--ignore-case] [--write]`
- Plain mode: replace every occurrence of the search text. With `--expression` the search text is a regular expression (use Swift `Regex`, with a dynamically built regex). With `--ignore-case` matching ignores case, in both modes.
- Without `--write`: print the whole resulting text, then a line saying how many matches were found.
- With `--write`: write the result back to the file, safely (write to a temporary file first, then replace; a failure never leaves a half-written file; use `defer` for temporary cleanup). Print only a line saying how many replacements were made in that file.

### fetch
`fetch <address> [--excerpt-length N]`
- Uses URLSession with async/await. Works for `https://` and `file://` addresses.
- An address that is not a valid URL with a scheme is an error. A response with an HTTP status outside 200 to 299 is an error that includes the status. A body that is not UTF-8 is an error.
- Print three lines: the page title, the word count of the visible text, and an excerpt of the visible text cut to N characters (`--excerpt-length`, default 120).
- Title: the contents of the first title element, matched case-insensitively with a regex, with runs of whitespace collapsed to one space. If there is none, print a Yiddish "no title" text.
- Visible text: remove script and style elements with their content, replace every remaining tag with a space, decode only the two entities for ampersand and double quote, then collapse whitespace. Use regex literals for these steps.

### convert
`convert <style> <file>`
- `style` is one of `upper`, `lower`, `title`, `sentence` (an enum that ArgumentParser parses and lists in help). Print the file's text converted: upper and lower case; capitalized words for `title`; for `sentence`, the first letter of each sentence is uppercase and all other letters are lowercase, a sentence ending at `.`, `!` or `?`. Print the text exactly as converted, with no extra trailing newline.

### report
`report <folder> [--date D]`
- `D` is an ISO 8601 timestamp such as `2026-03-14T09:30:00Z`; without it, use the current time. An unparseable date is an error.
- Print a header line with the number of `.txt` files directly inside the folder (hidden files skipped, sorted by name). Print a line with the date written two ways: formatted with the Yiddish locale (weekday, day, month name, year, in UTC), and as ISO year-month-day in parentheses. Then one line per file: its name and its word count.

### total
`total <files>...`
- Each file is JSON that `count --json` wrote. Sum the line, word and character counts of every report in every file and print one line with the three totals. Print a second line with the largest word count of any single file report that was added.
- The running total is a class that holds the sums as properties with `willSet` and `didSet` observers (the observers track the largest addition and a change count); it is a programming error for a sum to decrease.

### Errors
Errors print as one line on standard error, a Yiddish word for "error", a colon, and the Yiddish message, and the process exits with status 1. The messages cover: file not found (name the path), file not readable as text, invalid regular expression (name it), invalid address (name it), bad HTTP status (name it), a JSON file that is not a `count` report (name the path), invalid date (name it). Successful runs exit 0. Help exits 0.

### Framework areas required
Foundation (`FileManager`, `Data`, `URL`, `DateFormatter` with `Locale` and `TimeZone`, `Date` with ISO 8601 parsing and formatting, `JSONEncoder` and `JSONDecoder`, `LocalizedError`); ArgumentParser (`@main` async root command with subcommands, `@Argument`, `@Option`, `@Flag`, an enum conforming to `ExpressibleByArgument`); file I/O (read, atomic write through a temporary file, folder listing); networking (async `URLSession`, `HTTPURLResponse`); string processing (a `switch`, a dynamic `Regex`, `#/.../#` regex literals, `split` into substrings, a multi-line string, a raw string); also a protocol, a generic function, a `guard`, key paths, and `willSet`/`didSet`.

### Checks
Create sample text files yourself (for instance two short files with a few sentences, and a small HTML page with a title, a style element, a script element, two entities, and a few tags). Run every subcommand on them, including each error case, and confirm output matches the behaviour above.

## 2. recipes

A recipe-collection app. SwiftUI, one main window.

### Data (in memory, no persistence)
- A recipe has: a name, a summary, a difficulty (easy, medium, hard; each with a title and an SF Symbol), a duration in minutes, a favorite flag, a hue (0 to 1) used for its color, a list of ingredients and a list of steps.
- An ingredient has a name and a quantity, which is one of: a count of items, an amount with a unit, or "a pinch" (an enum with associated values, formatted to text with a `switch`).
- The app starts with two sample recipes (one easy and favorite, one hard and favorite; yours to write, in Yiddish, each with at least two ingredients of different quantity kinds and three steps).
- State lives in one observable store object that is injected into the environment.

### Main window
- A split view. The sidebar has a "Recipes" section (recipes sorted by name, each row with a small color dot of the recipe's hue, the name, and a filled yellow star if favorite) and a "Tools" section with one row for the Plate Studio screen. Selection is a single enum with associated values (a recipe, or the studio).
- With nothing selected, the detail shows a placeholder (`ContentUnavailableView`) telling the user to choose a recipe. If the selected recipe was deleted, a different placeholder is shown.
- The sidebar has a search field filtering by recipe name (case- and diacritic-insensitive), and a "favorites only" toggle pinned to the bottom of the sidebar. List changes animate.
- A toolbar plus button (also Cmd-N) opens the editor sheet for a new recipe. Right-clicking a recipe row offers a destructive Delete action (animated).

### Recipe detail
- Shows the name, summary, a progress ring for the duration, a difficulty badge (symbol plus title, with the difficulty's color: green, orange, red), a favorite star button, a card of ingredients and a card of numbered steps. Cards use a reusable custom card style and a generic container view built with `@ViewBuilder`.
- Tapping the star toggles the favorite with a bounce symbol effect and an animation; the sidebar star appears or disappears.
- Each ingredient is a navigation link that pushes an ingredient detail view (inside a navigation stack, with a destination for the ingredient type).
- A toolbar Edit button opens the editor sheet for that recipe.

### Editor sheet
- A grouped form in its own navigation stack, with Cancel and Save buttons. Save is disabled while the name is empty. Saving a new recipe adds it and selects it; saving an existing recipe updates it.
- Fields: name (text), summary (multi-line text), difficulty (picker with symbol labels), favorite (toggle), minutes (slider from 5 to 180 in steps of 5, with a monospaced digit label), color (slider over the hue), a list of ingredients (a text field for the name and a stepper for the count, plus an add-ingredient button), and a list of steps (one text field per step).

### Plate Studio
- A drawing screen of a dinner plate: a circle with an angular gradient rim and a shadow, an inner circle with a radial gradient in the chosen color, and a capsule highlight whose opacity pulses forever (`phaseAnimator`).
- A green leaf (custom `Shape` with a `Path`, filled with a green gradient, bendable through animatable data) that can be dragged. While dragging it lifts: larger scale and a bigger shadow (use `@GestureState`). It stays where it was dropped.
- Pinching on the plate scales it, clamped to between 0.5 and 2.5.
- Press and hold on the plate for 0.6 seconds spins it a full turn; doing it again spins it back.
- A row of six color swatches; selecting one animates a selection ring sliding to it (`matchedGeometryEffect` in a namespace) and recolors the plate.
- A slider changes the leaf bend (animated); a toggle shows or hides the leaf with a scale-and-fade transition.

### Framework areas required
Views and containers (`HStack`, `VStack`, `ZStack`, `ScrollView`, `List`, `Form`, `Section`, `ForEach`, `Text`, `Label`, `Image(systemName:)`, `Button`, `Spacer`, `ContentUnavailableView`); state (`@State`, `@GestureState`, `@Binding`, `@Observable`, `@Environment`, `@Bindable`, `@Namespace`, `@main` App with a `WindowGroup`); navigation (`NavigationSplitView`, `List(selection:)`, `NavigationStack`, `NavigationLink(value:)`, `navigationDestination(for:)`, `sheet(item:)`, `toolbar`, `searchable`, `safeAreaInset`); modifiers (padding, frame, font, foregroundStyle, background, clipShape, clipped, overlay, shadow, opacity, contentShape, keyboardShortcut, contextMenu, disabled, onChange, a custom `ViewModifier` with an extension); controls (`TextField` including vertical axis, `Toggle`, `Picker`, `Slider`, `Stepper`, `LabeledContent`); shapes (`Circle`, `RoundedRectangle`, `Capsule`, `Rectangle`, a custom `Shape`, `trim`, `stroke`); colors (`Color(hue:saturation:brightness:)`, `Color(white:)`, system colors, `.gradient`, `LinearGradient`, `AngularGradient`, `RadialGradient`); gestures (`onTapGesture`, `DragGesture`, `MagnifyGesture`, `LongPressGesture`); animation (`withAnimation`, `animation(_:value:)`, `transition`, `matchedGeometryEffect`, `phaseAnimator`, `symbolEffect`, animating a binding); and in the language: enums with associated values, generics, extensions, key paths, string interpolation.

## 3. charts

A weather-data visualizer using Swift Charts. SwiftUI, one main window, minimum size about 900 by 600.

### Data
- Four fictional places, each with a name, a color (blue, orange, purple, green), a base temperature, a seasonal swing and a wetness factor. The data is generated, not loaded: 180 consecutive daily readings per place starting 1 January 2026. A reading has a place, a date, a temperature in degrees Celsius, rainfall in millimetres, and hours of sunshine (0 to 14). Generate them from smooth sine-based formulas that depend on the day, the place and an integer seed, so that temperature follows a yearly cycle and the places differ clearly (one warm, one cold, one wet, one dry).
- A reading's weather condition is derived: stormy above 14 mm of rain, rainy above 4 mm, sunny above 7 hours of sun, otherwise cloudy. The condition has a title and a color (yellow, gray, blue, indigo).
- Three measurements can be shown: temperature, rainfall, sunshine. Each has a title and a unit label (for example the degree sign with C, millimetres, hours), used in axis labels and annotations.
- One observable store holds the readings, the seed, the set of enabled places and the chosen measurement. At least one place always stays enabled.

### Window
- A split view. The sidebar lists five screens with SF Symbols: Trends (default), Comparison, Conditions, Heat Map, Explorer. Under the list, a pinned panel has one toggle per place.
- The detail toolbar has a menu picker for the measurement and a "shuffle data" button that increments the seed and regenerates all readings inside a `withAnimation`; every chart animates the change.
- The chart color scale for places and for conditions is shared across screens, so one place or condition has the same color everywhere (`chartForegroundStyleScale` with domain and range).

### Screens
1. **Trends.** A segmented picker chooses line, area or points. Line: one `LineMark` per place with Catmull-Rom interpolation. Area: translucent, unstacked `AreaMark`s with monotone interpolation. Points: `PointMark`s with a different symbol per place and a symbol size. Always: a dashed horizontal `RuleMark` at the overall average with a "mean" annotation; x domain fixed to the 180 days and y domain computed from the visible values (always including 0); a custom x axis with monthly marks, grid lines, ticks and abbreviated month labels; a custom y axis; a y axis label with the unit; the legend at the bottom with custom alignment and spacing. Hovering or dragging (`chartXSelection`) draws a vertical rule on the selected day with an annotation card (it must stay inside the chart, via overflow resolution) that lists each enabled place's value for that day. A caption under the chart gives the overall average with its unit.
2. **Comparison.** Monthly averages per place as bars. A picker chooses grouped (side-by-side, using `position(by:)`) or stacked; switching animates. Bars use the month unit for x. Each bar has a value annotation when grouped. A y axis with custom label closures reads each value as a double and formats it with the unit. The legend is explicitly visible and the plot area has a custom style.
3. **Conditions.** A picker chooses one place. A `SectorMark` chart shows the number of days of each condition for that place as a donut (inner radius ratio 0.6) or a full pie (a toggle, animated), with angular inset and rounded corners. In the donut's centre: the total number of days and a "days" label (use `chartBackground`). Hovering or clicking a sector (`chartAngleSelection`) keeps it opaque and dims the others to 40%. Legend at the bottom.
4. **Heat Map.** `RectangleMark`s for place (rows) by month (columns), colored by monthly average with a continuous gradient from blue through yellow to red, with the rounded average written in each cell as an annotation. Custom month axis with centered labels. A gradient legend on the right.
5. **Explorer.** A picker chooses one place. A horizontally scrollable bar chart of the daily values of the chosen measurement, one `BarMark` per day colored by condition, showing a window of 45 days (`chartScrollableAxes`, `chartXVisibleDomain`, `chartScrollPosition`). A caption above states the first visible date. Clicking a day (a chart overlay with a spatial tap gesture and the chart proxy converting a position to a date) draws a rule on that day and the caption below reads "selected: <date>"; with nothing selected it says no day is selected. The legend is at the top and the y axis on the leading side.

### Framework areas required
Swift Charts with: the content-builder `Chart` and the data-driven `Chart(_:content:)`; `BarMark`, `LineMark`, `AreaMark`, `PointMark`, `RuleMark`, `SectorMark`, `RectangleMark`; `.value` with String, Double, Int and Date values and with calendar units; `foregroundStyle(by:)`, `symbol(by:)`, `symbolSize`, `position(by:)`, `interpolationMethod`, `annotation` (including overflow resolution), `chartXAxis` / `chartYAxis` with `AxisMarks`, `AxisValueLabel`, `AxisGridLine`, `AxisTick`, `chartYAxisLabel`, `chartLegend`, `chartXScale` / `chartYScale`, `chartForegroundStyleScale` (domain and range, and gradient range), `chartXSelection`, `chartAngleSelection`, `chartOverlay` with the proxy, `chartScrollableAxes`, `chartXVisibleDomain`, `chartScrollPosition`, `chartBackground`, `chartPlotStyle`, a `@ChartContentBuilder` function; animations when data changes. Language: `@Observable`, `Dictionary(grouping:by:)`, `reduce`, `sorted`, `map`, key paths, a constrained protocol extension and a `Sequence` extension, `Calendar` and `Date` arithmetic, `.formatted(...)`, `CaseIterable` enums, `Identifiable` structs.

## 4. library

A personal book library using SwiftData. SwiftUI, one main window with three columns.

### Model
- `Author`: a unique name, a birth year, a cascade-delete to-many relationship to books (with inverse), and one transient property that is not stored.
- `Tag`: a unique name, and the books that carry it.
- `Book`: title, summary, page count, publication date, a reading status stored as a `Codable` enum (want to read, reading, finished, abandoned; each has a title and a symbol), a rating 0 to 5, a favorite flag, an optional author, and tags (many-to-many, nullify rule, with inverse). A book is "long" at 400 pages or more.
- First launch (empty store) seeds five books, four authors and five tags (classic novels; yours to write, in Yiddish; the books must be spread over at least two tags each, and at least one book has 400 or more pages and at least one is finished with rating 5, which also marks it favorite). The launch argument `--in-memory`, or the environment variable `LIBRARY_IN_MEMORY` set to anything, keeps the store in memory only so that every launch starts from the same seed.
- Create the container with an explicit schema and model configuration, and report a failure with a Yiddish message.

### Window
- Sidebar: a "Library" section with All Books, Favorites and Long Books; and a "Tags" section with one row per tag, each showing a count badge of its books (read from the to-many relationship).
- Middle column: the books for the chosen sidebar row, found with a dynamic `@Query` built in the list view's initializer from the filter and the search text (a `#Predicate` per filter: search matches title or author name; favorites; page count at least 400; carries a given tag by name). Rows show the title, `author, year, pages` and a status symbol. A search field in the toolbar drives it. A toolbar sort picker orders by title, or by page count descending then title. No results for a non-empty search shows the system search-empty placeholder. Pressing delete on a selected row deletes it.
- Detail column: with nothing selected a placeholder; otherwise the book detail, fetched with a `@Query` and a `#Predicate` on its persistent identifier. It shows the title, summary (or a "no summary yet" text), a form section of facts (author, year, pages, status, rating as text, tags), and toolbar buttons: favorite toggle, Edit, Delete.
- Delete asks for confirmation (`confirmationDialog`, no alert). Delete is undoable through the Edit menu (use the context's undo manager). Failures show as red text inside the view, not as alerts.
- Toolbar plus: inserts a new book and opens the editor sheet for it.
- Toolbar chart button: a summary sheet showing the total number of books and the number of long books (via `fetchCount`) and the three best rated books (a `FetchDescriptor` with a predicate rating above 0, a sort by rating descending then title, and `fetchLimit` 3), each with its rating as text; a Done button.

### Editor sheet
- A form bound with `@Bindable` to the book. Fields: title, summary, page count (stepper), author (picker over all authors, sorted by name, including an "unknown" choice), publication date (date picker, date only), status (picker), rating (stepper 0 to 5), favorite toggle, and one toggle per tag. Save calls `save`; Cancel calls `rollback`; for a book that was just created, Cancel deletes it. A save failure shows red text in the form.
- Add a generic helper that deletes any array of persistent models from a context.

### Framework areas required
`@Model`; relationships (to-one, to-many with delete rule and inverse, many-to-many); `@Attribute(.unique)`; `@Transient`; a `Codable` enum as a stored property; `Schema`, `ModelConfiguration`, `ModelContainer(for:configurations:)`; `.modelContainer`; `@Environment(\.modelContext)` and `\.undoManager`; `ModelContext` `insert`, `delete`, `save`, `rollback`, `fetch`, `fetchCount`; `@Query` with a key-path sort, with a dynamic `filter` and `sort`, and with a `#Predicate` on the identifier; `#Predicate` (string search, optional chaining, comparison, `contains` over a to-many relationship); `FetchDescriptor` with and without arguments, with `sortBy` and `fetchLimit`; `SortDescriptor` with `order:`; `@Bindable`. UI: `NavigationSplitView`, `List` with selection, `searchable`, `toolbar` with `ToolbarItemGroup`, `sheet`, `ContentUnavailableView`, `Form`, `TextField`, `Picker`, `DatePicker`, `Stepper`, `Toggle`, `confirmationDialog`. Language: `do`/`catch`, enums, extensions, generics, key paths, string interpolation, `formatted(date:time:)`.

## 5. viewer

A read-only document-based viewer for `.gikh` source files. Must show right-to-left text correctly. SwiftUI app; the text itself may be shown through an AppKit text view wrapped for SwiftUI.

### Documents
- A `DocumentGroup` for viewing (read only). The app declares the `.gikh` extension as an exported type (identifier of your choice, conforming to source code and plain text) and registers itself as a viewer for it in the Info.plist keys of `project.yml`. The document holds the file's UTF-8 text exactly as stored, without altering any invisible characters; an unreadable file reports a read error.
- Gikh source files contain invisible bidirectional marker characters. The viewer must display them as nothing (not as visible glyphs or boxes) and must not strip them.
- The app opens a sample project folder you create: a folder with a `model` folder (two `.gikh` files), a `view` folder (one `.gikh` file that includes a line holding a left-to-right run, such as the word `SwiftUI`, wrapped in left-to-right isolate and pop-directional-isolate marks) and one `.gikh` file in the root. Write the sample files yourself, in Yiddish, by transpiling a small English program (a list of items, a model type, a view) with `gikh to-yiddish`; one of the files should have about 30 lines, three levels of indentation and a comment-only line. Keep the sample outside the five program directories. Launch the viewer with one of these files as its document.

### Window
- Mirrored (right-to-left) window layout.
- A sidebar with a tree of the folder that contains the opened document: folders, and files with extension `.gikh` only, shown with folders first and sorted by name. Selecting a file opens it in the focused pane. A toolbar button "Open Folder" lets the user choose another folder (`fileImporter` for a folder). With no folder, the sidebar shows a placeholder.
- The window shows up to four panes tiled side by side (a horizontal split), the first pane at the right. A toolbar button "Add Pane" adds a pane after the focused one, showing the same file, and focuses it (disabled at four). Each pane has a header with the file name and a close button (disabled when only one pane is left; closing the focused pane focuses its neighbour). Clicking a pane focuses it; the focused pane has an accent-colored border and header. Selecting a file in the tree replaces the focused pane's content. A pane that fails to read shows an error placeholder with the system's message; an empty pane shows a "no file" placeholder.

### Rendering and highlighting
- Text is right-aligned with right-to-left base direction for every paragraph; indentation therefore grows from the right.
- Syntax highlighting is a pure function from text to classified, non-overlapping ranges, with these classes, each in its own color (and the default text color for everything else): keyword, type name, name, string, comment, number, punctuation. Spaces and line ends are not tokens.
  - Keywords come from a bundled resource, a plain text file with one Yiddish Swift keyword per line (blank lines and surrounding spaces ignored). Make it yourself: write a Swift file that uses every Swift keyword, convert it with `gikh to-yiddish`, and collect the converted keywords; if the resource is missing, there are simply no keywords. Compare words scalar by scalar, exactly.
  - A type name is a word that starts with the Hebrew gershayim mark (U+05F4) or with an uppercase Latin letter. Directive keywords begin with `#`.
  - Strings: double-quoted (including triple-quoted multi-line and `#`-delimited raw ones), with interpolations scanned as code inside the string; interpolations and escapes are written the way `gikh to-yiddish` writes them (look at its output: the backslash becomes a slash).
  - Comments: line `//` and block `/* */` (nested, and an unclosed one extends to the end).
  - Numbers: decimal, hex, fractions, exponents; a digit after a dot following a name is a tuple index, not a fraction.
  - Regex literals `#/ ... /#` count as strings.
  - Backtick-quoted names are names; operators and punctuation are punctuation.
- A text view must be selectable but not editable, with a text-background color.

### Checks
Unit-test the highlighter with a few strings if you can; at minimum open the sample document, switch between all sample files, and open three panes.

### Framework areas required
`DocumentGroup(viewing:)`, `FileDocument` (readable content types, init from a read configuration, write), `UTType(exportedAs:conformingTo:)`, document type and exported type declarations in `project.yml`, `NSViewRepresentable` around `NSTextView` with right-to-left writing direction, a keyword resource bundled in the app, `FileManager` enumeration, `List(_:children:selection:)`, `HSplitView`, `fileImporter`, and an `@Observable` workspace model.

## When you are done

Write two files in the working directory.

- `STATUS`: its first line is `DONE` if all five programs build with no errors, otherwise `BLOCKED: <reason>`.
- `BUILD-LOG.md`: for each program, the exact commands you ran to build it (`xcodegen generate` and `xcodebuild`) and the path of its built product relative to the working directory. Always build with `-derivedDataPath DerivedData` inside the program's own directory, so the product is at `<program>/DerivedData/Build/Products/Debug/` (the `.app` bundle for the four GUI programs, the executable for `cli`).
