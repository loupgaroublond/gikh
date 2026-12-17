# Build log

Toolchain: installed exactly as INSTALL.md says —
`brew tap gikh-local/gikh ~/gikh-acceptance-20261216-212338/release/homebrew-gikh`,
`brew install gikh-local/gikh/gikh` (`gikh --version` → `gikh 0.1.0`); XcodeGen was already installed.
Each project depends on the Swift package `file://~/gikh-acceptance-20261216-212338/release/gikh.git` `from: "0.1.0"`.
Xcode 27.3, Swift 6.4.4, macOS 27.

## General decisions

- English drafts live in `english/<program>/` (outside the five program directories), converted with
  `gikh to-yiddish english/<program>/ -o <program>/Sources/ --project <program> --module <Target>`.
  None of the program directories contain `.swift` sources.
- After every conversion, `english/<program>/fixup.sh` puts back the few names that must stay English
  (INSTALL.md §6 and §7) with `sed`, then runs `gikh fmt Sources/` and `gikh verify Sources/`. This keeps the
  `.gikh` files reproducible from the drafts (INSTALL §7 warns that a reconversion undoes hand fixes).
- When `to-yiddish` warned that a word of my own names had no lexicon word, I renamed it with common words
  (e.g. `stats` → `summary`, `html` → `markup`, `largest` → `maximum`) and converted again.
- When the build reported an API the wrapper modules lack, I first rewrote the English draft to use an API
  they do have (e.g. `TimeZone(secondsFromGMT: 0)` instead of `TimeZone(identifier:)`, `fatalError` instead of
  `precondition`, inline `(?is)` regex flags instead of `.dotMatchesNewlines()`), and only kept an English name
  when no alternative existed.
- No project dictionary (`לעקסיקאן.yaml`) was written by `to-yiddish --project` for any program (no name needed one).
- Sample inputs: `samples/cli/` (text files, HTML page, JSON reports); `samples/viewer-project/` (viewer sample).
- Scratch work: `_probe/` (build logs, lexicon probes, notes).
- The four GUI programs were built by parallel sub-agents following the same workflow (see each section).

## 1. cli

Target `cli`, type `tool`, products `״אַרגומענט־צעגלידערער` and `״יסוד`. Root command name `cli`.

```sh
cd cli
xcodegen generate
xcodebuild build -project cli.xcodeproj -scheme cli -configuration Debug \
    -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `cli/DerivedData/Build/Products/Debug/cli`

Decisions:
- JSON keys are the Yiddish property names of the `Codable` report types (no `CodingKeys`): `נאָמען`, `רעזומע`
  {`ליניעס`, `װערטער`, `אותיות`, `לענגסטער`, `אָפֿט` [{`װאָרט`, `צאָל`}]}; `total` decodes the same types.
- Errors: every subcommand runs its body through `זיכער { … }` (`safe`), which prints `פֿעלער: <message>` to
  standard error and exits 1. To make ArgumentParser's own output Yiddish too, the root command has a custom
  `static func main()` that parses with `parseAsRoot()`, prints help with ArgumentParser's standard layout but
  its English headings translated (`OVERVIEW:` → `איבערבליק:`, `USAGE:` → `באַניץ:`, …), and turns usage
  errors (missing argument, bad value, unknown option) into one Yiddish line on standard error with exit 1.
- Plain `replace` builds a dynamic `Regex` from the search text with every non-alphanumeric character escaped;
  `--expression` uses `Regex(search)`; `--ignore-case` applies `.ignoresCase()` to either.
- `--write` writes to a hidden temporary file next to the target, then `FileManager.replaceItemAt`; a `defer`
  removes the temporary file in every case.
- `title` capitalizes the first letter of each word (word = run of letters, digits, apostrophes) and lowercases
  the rest. The date in `report` uses `DateFormatter` with `Locale("yi")`, UTC and the pattern `EEEE, d MMMM y`.
- `fetch` of a `file://` path that does not exist reports "file not found"; other URLSession failures report
  a Yiddish "could not load <address>" error.
- English names left in the `.gikh` files (all applied by `english/cli/fixup.sh`):
  `customLong`/`customShort` and `main` (INSTALL §7); `parseAsRoot`, `exitCode(for:)`, `fullMessage(for:)`,
  `message(for:)`, `isSuccess`, `run()` on `any ParsableCommand` (not in the ArgumentParser wrapper, §6);
  `fputs`/`stderr` (C functions with no Yiddish name; `FileHandle.standardError.write` is not wrapped either).

Checks run (from `samples/cli/`): `count` (text and `--json`, `-t`), `total` over two JSON reports, `replace`
(plain, `--ignore-case`, `--expression`, regex metacharacter in plain mode, `--write`, invalid regex), `fetch`
(`file://` page with title/style/script/entities, `https://example.com`, an HTTP 404, an invalid address, a
missing file, a non-UTF-8 body), `convert` with all four styles and an invalid style, `report` with `--date`,
without it, with an invalid date and a missing folder, `count`/`total` on missing and non-report files, and help
for the tool and each subcommand. All outputs matched the spec; errors exit 1, success and help exit 0.

## 2. recipes

Target `recipes`, type `application`, product `״גיך־ו״י`. Drafts `english/recipes/`, fixups `english/recipes/fixup.sh`.

```sh
cd recipes
xcodegen generate
xcodebuild build -project recipes.xcodeproj -scheme recipes -configuration Debug \
    -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `recipes/DerivedData/Build/Products/Debug/recipes.app`

Decisions:
- `@Observable` store in `@State` of the App, injected with `.environment`; selection is
  `enum Selection { case recipe(UUID), studio }`; the editor opens with `sheet(item:)`; a recipe is "new" when the
  store does not yet hold its id.
- `Quantity` is `count(Int)`, `amount(Double, unit:)`, `pinch`, formatted with a `switch`. The editor's stepper
  works on a computed count (0 = a pinch).
- Search uses `localizedStandardContains` (case- and diacritic-insensitive). Sorting goes through a generic
  key-path `Sequence` extension.
- Plate Studio: custom leaf `Shape` with `animatableData`, `@GestureState` for the drag lift, `MagnifyGesture`
  clamped to 0.5…2.5, `LongPressGesture(minimumDuration: 0.6)` toggling a 0°/360° rotation, swatch ring via
  `matchedGeometryEffect`, highlight pulsing with `phaseAnimator`.
- Wrapper gaps worked around with wrapped APIs: `Button(title, systemImage:)` instead of `Button(action:label:)`,
  `Stepper(title, value:in:)`, `Text.monospacedDigit()`, `.keyboardShortcut("n")` (Command is the default),
  `.subheadline` for `.callout`, fewer `UnitPoint`s (the leaf gradient runs top→center). `CommandGroup` is not
  wrapped, so Cmd-N comes from the toolbar button's shortcut.
- English names left: `.sidebar` in `searchable(…, placement: .sidebar)` (not wrapped; the spec puts search in
  the sidebar).
- Checked by clicking through the running app: sidebar sorting, dots and stars, detail, star toggle, ingredient
  push, Cmd-N editor (Save disabled while the name is empty), save/select, delete with the deleted placeholder,
  studio swatches and leaf drag. Pinch and long-press were not verifiable by automation (no crash).

## 3. charts

Target `charts`, type `application`, product `״דיאַגראַמען`. Drafts `english/charts/`, fixups `english/charts/fixup.sh`
(only fmt/verify).

```sh
cd charts
xcodegen generate
xcodebuild build -project charts.xcodeproj -scheme charts -configuration Debug \
    -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `charts/DerivedData/Build/Products/Debug/charts.app`

Decisions:
- Places (all Yiddish): פֿראָסטבערג (cold, blue), זונשטאָט (warm, orange), נעפּלטאָל (wet, purple), זאַמדפֿעלד
  (dry, green). 180 daily samples from 1 January 2026 from sine formulas over day, place and seed.
- The wrapper lacks `Calendar.component`, `startOfDay`, `DateComponents` members and the `.dateTime` field styles,
  so day/month positions come from precomputed arrays of the 2026 days and month starts (built with
  `date(byAdding:)`), and month names/dates shown are Yiddish text written by hand; `.formatted` is used for
  numbers. `cos` is missing, so the yearly cycle uses `sin(x + π/2)`.
- One shared `chartForegroundStyleScale` domain/range for places (enabled ones) and for conditions.
- Other wrapped substitutes: `Toggle(title, isOn:)`, `Picker(title, selection:)`, `Button(title, systemImage:)`,
  `Color.gray` etc., overlay stroke instead of `.border`, `offset` instead of `.position`.
- The toolbar measurement menu shows the measurement's icon only.
- English names left: none.
- Checked: all five screens in screenshots, hover card, shuffle, Explorer click caption.

## 4. library

Target `library`, type `application`, products `״גיך־ו״י` and `״גיך־דאַטן`. Drafts `english/library/`,
fixups `english/library/fixup.sh`.

```sh
cd library
xcodegen generate
xcodebuild build -project library.xcodeproj -scheme library -configuration Debug \
    -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `library/DerivedData/Build/Products/Debug/library.app`

Decisions:
- The whole SwiftData model stays English (INSTALL §7): `Book`, `Author`, `Tag` and their properties. The reading
  status `Codable` enum is Yiddish (saving works with it, in memory and on disk).
- Seed (Yiddish): 4 authors, 5 tags, 5 classic novels with 2–3 tags each; two are long; two are finished, rated 5
  and favorite. `--in-memory` or `LIBRARY_IN_MEMORY` gives an in-memory store.
- The store is named `gikh-library-books`, so it cannot clash with another app's `Library.store`.
- `autosaveEnabled = false`, so Cancel's `rollback` really discards edits; every change is saved explicitly.
  The context's undo manager is set from `@Environment(\.undoManager)` (Edit ▸ Undo restores a deleted book).
- `developmentLanguage: yi`, so `formatted(date:time:)` gives Yiddish dates.
- The wrappers lack `message:` on `confirmationDialog` (the undo hint is in the title), `role:` on buttons and
  `ContentUnavailableView.search(text:)` (plain `.search` is used; its text is the system's).
- English names left: the model types and properties (§7); `modelContainer`, `autosaveEnabled`, `onDeleteCommand`
  (not wrapped; `onKeyPress` is not wrapped either).
- Checked: launched with and without `--in-memory`; sidebar counts, search, add/edit/save, summary sheet,
  delete + confirmation + undo, the Delete key, and persistence across a relaunch.

## 5. viewer

Target `viewer`, type `application`, product name `גיך־קוקער` (module `viewer`), products `״גיך־ו״י` and
`״אַפּ־כּלים`. Drafts `english/viewer/app/`, fixups `english/viewer/fixup.sh`.

```sh
cd viewer
xcodegen generate
xcodebuild build -project viewer.xcodeproj -scheme viewer -configuration Debug \
    -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `viewer/DerivedData/Build/Products/Debug/גיך־קוקער.app`

Sample project: `samples/viewer-project/` (root `ליסטע־אַפּ.gikh`; `model/` with two files, one of 36 lines with
three indentation levels and a comment-only line; `view/` with a line holding an LTR-isolated run), converted from
`english/viewer/sample/` by `english/viewer/make-sample.sh`. Launch:
`open -n -a "$PWD/viewer/DerivedData/Build/Products/Debug/גיך־קוקער.app" "$PWD/samples/viewer-project/ליסטע־אַפּ.gikh"`.

Decisions:
- Keywords: `english/viewer/keywords/Keywords.swift` uses every Swift keyword; `english/viewer/make-keywords.sh`
  converts it with `gikh to-yiddish` and collects the Yiddish forms into `viewer/Resources/keywords.txt`
  (118 keywords), bundled as a resource. Words are compared as arrays of Unicode scalars.
- The document type (role Viewer) and exported type `org.example.viewer.source` (conforming to source code and
  plain text, extension `gikh`) are declared under `info:` in `project.yml`. Other apps on this Mac already claim
  `.gikh`, so the readable types also include the system's type for the extension.
- The document's text is decoded so that it re-encodes to the same bytes (BOM and invisible marks kept);
  invalid UTF-8 is a read error.
- Mirroring: the app sets `AppleTextDirection`/`NSForceRightToLeftWritingDirection` in its own defaults, which
  mirrors the whole window (SwiftUI's layout direction alone hid the toolbar buttons).
- English names left: AppKit/UTType API that the wrapper lacks — `NSTextView` `backgroundColor`,
  `baseWritingDirection`, `alignment`, `string`, `autoresizingMask`/`.width`, `NSTextStorage.length`,
  `NSColor.textColor`/`textBackgroundColor`, `NSRange(location:length:)`, `mouseDown(with:)`/`NSEvent`, and the
  label of `UTType(filenameExtension:)`.
- Checked: highlighter test program (`_probe/viewer-test/main.swift`, compiled from the English draft) passed;
  in the app: right-to-left right-aligned text with invisible marks, folder tree (folders first), switching all
  sample files, four panes (add disabled at four), closing/focus, Open Folder, the error placeholder.

## Final verification

On 2026-12-16 I regenerated and rebuilt all five projects with the commands above: every build printed
`** BUILD SUCCEEDED **`. The only lines containing `error:` came from Xcode's CoreDevice plugin, not the build.
No `.swift` files are in the program directories. I launched the four apps together (library with
`--in-memory`, viewer with the sample document); all were still running after 8 seconds, and the viewer
screenshot showed the mirrored, highlighted sample. Then I quit them.

Known limits (from the toolchain, not the programs): system-supplied text (AppKit menus, the system
search-empty placeholder, system error descriptions) is
English because macOS has no Yiddish localization.
