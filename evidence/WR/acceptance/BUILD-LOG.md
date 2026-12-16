# Build log

Toolchain (as INSTALL.md says):

```sh
brew tap gikh-local/gikh ~/gikh-acceptance-20261215-191922/release/homebrew-gikh
brew install gikh-local/gikh/gikh
gikh --version            # gikh 0.1.0
```

XcodeGen was already installed. Each project depends on the Swift package
`file://~/gikh-acceptance-20261215-191922/release/gikh.git` from 0.1.0, as INSTALL.md §4 shows.
Machine: macOS 27.0.1, Xcode 27.3.

## How the sources are made

- The English Swift drafts are in `drafts/<program>/en/`, outside the five program directories. The program
  directories hold only `.gikh` sources.
- `drafts/tools/build.sh <program>` runs the whole pipeline:
  1. `gikh to-yiddish drafts/<program>/en/ -o <program>/Sources/ --project <program> --module <target>`
  2. applies `drafts/<program>/english-names.sed`, if there is one. This puts back the English API names
     the wrapper modules do not provide (INSTALL.md §6).
  3. `gikh fmt Sources/` and `gikh verify Sources/`
  4. `xcodegen generate` and the `xcodebuild` line below, run in the program directory.
- `to-yiddish` wrote no `לעקסיקאן.yaml` for any program; no project dictionary entries were needed.
- Each target name is the directory name, in ASCII, so the scheme, product and paths are predictable. Each
  GUI app gets a Yiddish `CFBundleDisplayName`. Bundle identifiers are `org.example.<program>`.

## Commands per program (run inside the program directory)

| Program | Commands | Product (relative to the working directory) |
|---|---|---|
| cli | `xcodegen generate`<br>`xcodebuild build -project cli.xcodeproj -scheme cli -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation` | `cli/DerivedData/Build/Products/Debug/cli` |
| recipes | `xcodegen generate`<br>`xcodebuild build -project recipes.xcodeproj -scheme recipes -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation` | `recipes/DerivedData/Build/Products/Debug/recipes.app` |
| charts | `xcodegen generate`<br>`xcodebuild build -project charts.xcodeproj -scheme charts -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation` | `charts/DerivedData/Build/Products/Debug/charts.app` |
| library | `xcodegen generate`<br>`xcodebuild build -project library.xcodeproj -scheme library -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation` | `library/DerivedData/Build/Products/Debug/library.app` |
| viewer | `xcodegen generate`<br>`xcodebuild build -project viewer.xcodeproj -scheme viewer -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation` | `viewer/DerivedData/Build/Products/Debug/viewer.app` |

Final check: every program was converted again from its drafts and rebuilt. Each ended with `** BUILD SUCCEEDED **`
and `gikh verify` reported no problems. Each GUI app was launched and was still running with a window after
several seconds (library with `--in-memory`; viewer with a sample `.gikh` file). The CLI's subcommands were
run on sample files (below).

Work split: I built `cli` myself. The four apps were built by four parallel subagents, all following one brief
(`drafts/tools/BRIEF.md`). I then rebuilt and launch-checked each app myself.

## cli

- Depends on `״יסוד` and `״אַרגומענט־צעגלידערער`. The tool's command name is `cli`.
- ArgumentParser takes option and subcommand names from Swift identifiers, and Gikh makes those Yiddish. So
  every user-typed name is given as an English string literal: `commandName: "count"`,
  `.customLong("top")`, `.customShort("t")`, and the enum raw values `"upper"`, `"lower"`, and so on.
- Help: the root command has a custom async `main()` that catches help (CleanExit). It replaces the standard
  layout's English headings with Yiddish (USAGE→באַניץ, OPTIONS→אָפּציעס, …), so the layout stays
  ArgumentParser's own. One leftover is ArgumentParser's value placeholder `<top>`, which comes from the
  English option name. Renaming it needs `ArgumentHelp(valueName:)`, which the wrapper does not provide.
- Errors are one line on stderr, `טעות: <Yiddish message>`, with exit status 1. ArgumentParser's own usage
  errors (for example a missing argument or an unknown style) print a general Yiddish usage error, also with
  status 1. Help exits 0.
- JSON keys are the Yiddish property names (`טעקע`, `סטאַטיסטיק`, `ליניעס`, `װערטער`, `אותיות`,
  `לענגסטער־װאָרט`, `אָפֿט־װערטער`, `װאָרט`, `צאָל`). Gikh translates the name `CodingKeys`, so Swift ignores
  a custom CodingKeys enum; I dropped it.
- Plain-mode replace escapes the search text into a regex built at run time (the wrapper has no
  `Regex(verbatim:)` name). That plain-mode regex has no multiline anchors.
- `report` formats the date with a `DateFormatter` in locale `yi` and time zone GMT+0 (the wrapper has no
  `TimeZone(identifier:)`), with format `EEEE, d MMMM y`.
- English names in the `.gikh` files (`drafts/cli/english-names.sed`):
  - `customShort` and `customLong`: needed for English option names.
  - `parseAsRoot`, `exitCode(for:)`, `.isSuccess` and `fullMessage(for:)`: for the custom error and help output.
  - `main`: Gikh translated it, and the custom entry point was then silently not used.
  - `run()`: for the sync help command.
  - `standardError.write` and `exit`.
  - `Never`: to-yiddish leaves it English.
- Checks: sample files are in `drafts/cli/samples/` (two text files, an HTML page with a title, style, script,
  `&amp;` and `&quot;`, a folder with a hidden file, a non-UTF-8 file, and a non-report JSON file). I ran every
  subcommand and every error case: missing file, unreadable text, bad regex, bad address, HTTP 404, non-report
  JSON, bad date, missing folder. Output matched the spec, and the exit codes were 0 for success and help, 1 for
  errors.

## recipes

- No English names left from conversion; `english-names.sed` puts back `.bottom` (a `LinearGradient` end
  point) and `.sidebar` (the search field placement), which the wrapper lacks.
- Dropped `.commands { CommandGroup(replacing: .newItem) }`, which is not wrapped. Cmd-N goes to the toolbar
  plus button through `.keyboardShortcut("n")`.
- The long-press and pinch are two separate `.gesture`s on the plate, because `simultaneousGesture` is not
  wrapped.
- The ingredient stepper is bound to a computed count. Stepping turns an amount or a pinch into a count of
  items.
- Checked with screenshots: the empty placeholder, the detail view, Plate Studio, the editor, and Cmd-N. The
  gestures and right-click Delete compile but were not driven by script.

## charts

- No English names in the `.gikh` files and no sed file. Every gap in the wrappers was worked around in the
  draft, for example `Location` instead of `Place` and `Sample` instead of `Reading`.
- Month and day labels use a `DateFormatter` with locale `yi`, because format-style `.locale(...)` is not
  wrapped.
- The plot area border is an overlay stroke, because `.border` is not wrapped. The donut centre label is
  placed through the plot frame's `midX`/`midY`.
- Checked with screenshots of all five screens. Hover, click and shuffle compile but were not driven by script.

## library

- SwiftData crashes when an entity or stored property has a non-ASCII name; the subagent reproduced this in
  standalone tests. So the model classes `Book`, `Author` and `Tag` and their stored properties stay English,
  put back by `english-names.sed`. All other code uses Yiddish typealiases and Yiddish names. This is the
  largest group of English names.
- Other English names the wrappers lack: `modelContainer`, `autosaveEnabled`, `scenePhase`, `.active`,
  `onDeleteCommand(perform:)`, `removeAllActions` and `search(text:)`.
- The empty-search view is the system `ContentUnavailableView.search(text:)`, as the spec requires. Its wording
  comes from macOS and is English on this machine, like the system menus. The delete `confirmationDialog` has a
  Yiddish title and buttons but no `message:` text: the wrapper has no overload with `message:`.
- Undo: SwiftData loses an undone deletion at the next save if the deletion was already saved. So deletions are
  not saved immediately. Each save clears the undo stack, and the app saves when it stops being active. Autosave
  is off, so the editor's Cancel (`rollback`) really discards changes.
- The store file is `~/Library/Application Support/org.example.library.store`. `--in-memory` or
  `LIBRARY_IN_MEMORY` keeps the store in memory. Dates show in Yiddish because `developmentLanguage: yi` is set
  and the app sets `AppleLocale=yi` in its own defaults domain.
- `.frame(minWidth:minHeight:)` on the root view kept the window from appearing, so the app uses
  `.defaultSize(width: 1250, height: 700)` instead.
- Checked by driving the app with `--in-memory`: filters, search, sort, detail, favourite, edit, delete with
  confirmation and undo, plus and cancel, the summary sheet and the Delete key. Seeding happened only once
  across two persistent launches.

## viewer

- The sample project is `sample-project/` in the working directory. It was converted with to-yiddish from
  `drafts/viewer-sample/en` by `drafts/viewer-sample/make.sh`. `view/ListView.gikh` is 34 lines long and
  contains a left-to-right isolated `#/SwiftUI/#` run.
- The keyword resource `viewer/Resources/keywords.txt` has 118 keywords. It was collected from
  `drafts/viewer-keywords/en/Keywords.swift` (every Swift keyword) after conversion, using
  `drafts/viewer-keywords/collect.py`.
- Exported type `org.example.viewer.gikh` (extension `gikh`, conforming to public.source-code and
  public.plain-text), with the document type set to Viewer, in `project.yml` Info.plist properties.
  `readableContentTypes` also accepts whatever type the system reports for `.gikh`: other apps on this
  machine already claim the extension, and the DocumentGroup otherwise opened no window.
- The toolbar buttons are icon-only, with Yiddish help text. In the mirrored split view, titled buttons fell
  into the overflow menu.
- English names (to-yiddish left them English or the wrappers lack them): `NSColor.textColor`,
  `NSRange(location:length:)`, `NSEvent`, `mouseDown(with:)`, `filenameExtension`, `autoresizingMask = [.width]`
  and `maxSize`.
- Highlighter unit tests are in `drafts/viewer-tests/main.swift`, built with swiftc from the English draft; all
  pass. Checked with screenshots: a sample document opens, all four sample files can be selected, three and four
  panes work, focus moves on close, and an invalid file shows the error placeholder.

## Decisions overall

- System-supplied UI text (the app menus, the system search placeholder, the system's file-read error
  messages) is macOS's own and appears in English on this English-language Mac; the apps' own visible text is
  all Yiddish.
- English names were kept only where a wrapper does not provide the Yiddish name, or where something outside
  the code reads the spelling (CLI option names, SwiftData schema names). Every one comes from a sed file under
  `drafts/`, so the conversion can be reproduced.
