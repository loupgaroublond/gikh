# W09e Mode A report: the Gikh code viewer

The English (Mode A) original of example app 5 is in `.mode-a/viewer/`. That folder is gitignored. The app is called `GikhViewer`. It is a macOS SwiftUI document-based app that opens `.gikh` files read-only. It highlights their syntax, draws them right to left with the bidi markers invisible, shows a file-tree sidebar of the project folder, and tiles up to four files side by side in one window.

**The app was NOT launched.** No `open` was run and no screenshot was taken. Only `xcodegen`, `xcodebuild` and a `swiftc` command-line harness were run.

## The five features

| # | Feature | How |
|---|---|---|
| 1 | Open a `.gikh` file (W10.1) | `project.yml` declares the document type `Gikh Source` (role Viewer, rank Owner, content type `org.gikh.source`). It also declares an exported UTI `org.gikh.source` with extension `gikh`, conforming to `public.source-code` and `public.plain-text`. I checked that both appear in the built app's `Info.plist`. In Swift, `UTType(exportedAs: "org.gikh.source", conformingTo: .sourceCode)` is the `FileDocument`'s only readable type, and `DocumentGroup(viewing: SourceDocument.self)` gives the open dialog, File > Open and `open -a`. The xcodebuild log contains `RegisterWithLaunchServices` for the built `.app`. |
| 2 | RTL rendering (W10.2) | The text view is an `NSTextView` (from `NSTextView.scrollableTextView()`) inside an `NSViewRepresentable`. It is read-only and selectable, with the find bar on. Every paragraph of the attributed string has `baseWritingDirection = .rightToLeft` and `alignment = .right`. The markers are default-ignorable (CoreText does not draw them), and they also get the colour `.clear`. Indentation comes after the line-start RLM, so in a right-to-left paragraph it grows from the right. The monospaced system font gives the spaces a fixed width. |
| 3 | Highlighting (W10.3) | `SyntaxHighlighter.tokens(in:) -> [HighlightToken]` is a pure type that uses only the Swift standard library. A `HighlightToken` is a `Range<String.Index>` plus a `TokenKind`: keyword, typeName, name, string, comment, number, punctuation or marker. Whitespace is not a token. It follows `docs/mode-b-lexer.md`: words over Swift's identifier scalars (״ and ־ included), keywords matched as whole words by exact scalars, `#` keywords, backticked names, `$` names, numbers (fractions, exponents, tuple indices), operators with Mode B's `\`, the key-path `/`, strings (raw, multi-line, escapes, `/(…)` interpolation scanned as code), extended regex literals, and nested block comments. It never throws, so text the real lexer would reject still gets colours. The keyword words come from the bundled `Resources/Keywords.txt`, which `make-keywords.py` generates. `SourceStyle` maps each class to a colour: keyword pink and semibold, type name purple, name teal, string red, comment green, number orange, punctuation secondary label colour, marker clear. |
| 4 | File-tree sidebar (W10.4) | `FileTree.nodes(in:)` lists a folder with `FileManager.contentsOfDirectory(at:includingPropertiesForKeys:options:)`, recursively and at most 8 levels deep. Hidden items are skipped, and so are folders with no `.gikh` file at any depth. Folders come first, then files, each sorted by `localizedStandardCompare`. The sidebar is `List(_:children:selection:)` with the `.rightToLeft` layout direction. When a window opens, its document's own folder is shown. "Open Folder" (toolbar, `fileImporter` with `.folder`) chooses another one. Selecting a `.gikh` file opens it in the focused pane. |
| 5 | Tiling (W10.5) | An `HSplitView` holds the window's panes, at most four. The first pane is on the right, because the panes are laid out in reversed order for right-to-left reading. "Add Pane" (toolbar) copies the focused pane and focuses the copy, and the next sidebar choice then loads into it. Each pane has a header that focuses the pane when tapped, and an x button that closes it (the last pane cannot be closed). The focused pane has an accent border. |

## Decision: NSTextView, not SwiftUI Text/TextEditor

I chose an `NSTextView` wrapped in `NSViewRepresentable`, which the design doc allows "where RTL highlighting requires one". The reasons:

1. **Direction per paragraph.** `NSParagraphStyle.baseWritingDirection = .rightToLeft` fixes every line's direction explicitly. That includes lines whose first strong character is not Hebrew, such as `}` or an untranslated LTR run. The design doc names exactly this as the failure of per-line direction guessing. In SwiftUI, `.environment(\.layoutDirection, .rightToLeft)` mirrors the layout but does not set the bidi paragraph level of each line inside a `Text`.
2. **Highlighting on exact ranges.** Colours are attributes on the token ranges (`NSRange(_:in:)` from `Range<String.Index>`), applied once per text. With a SwiftUI `Text(AttributedString)` the whole file would have to be rebuilt as an `AttributedString` and laid out by SwiftUI, with no control of paragraph direction. `TextEditor` is editable, while this is a viewer.
3. **Free behaviour.** TextKit handles large files, selection, copy and the find bar.

The cost is one AppKit wrapper with no selectors, no `@objc` and no subclassing. The rest of the window (sidebar, panes, toolbar) is SwiftUI.

## Constraints for later conversion

- **Identifiers.** Every declared identifier is built from real English words. The only acronyms are `URL` and `ID`. `WORDS.md` lists all 146 words.
- **What I renamed.** I renamed three identifiers to meet the constraint: `isASCIILetter` → `isLatinLetter`, `scanBacktickedWord` → `scanEscapedName`, `scanRegex` → `scanRegularExpression`.
- **Strings.** User-visible strings are plain English: "Open Folder", "Add Pane", "Close Pane", "No File", "Cannot Open File", "No Folder", "Untitled", and the help and description texts. SF Symbol names are string literals.
- **What the code avoids.** There are no bare `/…/` regex literals, no `#selector` and no `@objc`.
- **Gikh-specific naming.** No identifier contains "Gikh". The UTI constant is `UTType.yiddishSource` and the document is `SourceDocument`. "Gikh" appears only in strings, `project.yml` and the plist.
- **Key paths.** The key paths `\.isNewline`, `\.children` and `\.layoutDirection` will become `/.…` in Mode B.
- **Protocol requirements.** These are English fallbacks in Mode C: `body`, `readableContentTypes`, `init(configuration:)`, `fileWrapper(configuration:)`, `makeNSView(context:)`, `updateNSView(_:context:)`, `makeCoordinator()`, `Coordinator` and `id`.
- **Attributes and macros.** These go through dictionary 5: `@main`, `@MainActor`, `@Observable`, `@State`, `@Bindable` and `@ViewBuilder`.

## Files (`.mode-a/viewer/`)

| File | Lines | What |
|---|---|---|
| `Sources/CodeViewerApp.swift` | 12 | `@main`, `DocumentGroup(viewing:)` |
| `Sources/SourceDocument.swift` | 31 | `UTType.yiddishSource`, `SourceDocument: FileDocument` |
| `Sources/SyntaxHighlighter.swift` | 324 | `TokenKind`, `HighlightToken`, `SyntaxHighlighter`, the private `TokenScanner`, `CharacterClass` |
| `Sources/KeywordList.swift` | 25 | reads `Keywords.txt` (`words(in:)` is pure; `bundledWords(in:)`), `bundledHighlighter` |
| `Sources/SourceTextView.swift` | 86 | `NSViewRepresentable` around `NSTextView`; `SourceStyle` (colours, RTL paragraph style) |
| `Sources/FileTree.swift` | 50 | `FileNode`, `FileTree.nodes(in:)` |
| `Sources/Workspace.swift` | 107 | `@Observable` per-window state: root folder, tree, panes, focus, selection |
| `Sources/DocumentWindow.swift` | 66 | `NavigationSplitView`, toolbar, `fileImporter`; `FileTreeSidebar` |
| `Sources/PaneViews.swift` | 79 | `PaneSplitView` (`HSplitView`), `PaneView` |
| **Swift in the app** | **780** | |
| `Harness/main.swift` | 83 | command-line harness for the highlighter (not part of the app) |
| `Resources/Keywords.txt` | 114 | the Yiddish keyword words, one per line (bundled) |
| `make-keywords.py` | 50 | generates `Keywords.txt` from the lexicon |
| `Samples/make-samples.py` | 193 | generates the sample project |
| `Samples/בײַשפּיל/״ליסטע־אַפּ.gikh` | 11 | the app entry point (`@הויפּט`), the one LTR run `SwiftUI` |
| `Samples/בײַשפּיל/מאָדעל/״זאַך.gikh` | 19 | a struct with an interpolated string, `///` and trailing `//` comments |
| `Samples/בײַשפּיל/מאָדעל/״ליסטע.gikh` | 31 | key path `/.נאָמען`, division `\`, closures with `$0`, `היטער`, `אויב לאָז`, a block comment |
| `Samples/בײַשפּיל/בליק/״הויפּט־בליק.gikh` | 23 | a SwiftUI-style view, `@״צושטאַנד`, `$נײַער־נאָמען`, `12.5` |
| `project.yml` | 49 | xcodegen: application, macOS 27, Swift 6, warnings as errors, ad-hoc signing, document type and UTI |
| `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`, `SCREENS.md` | | deliverables (W09e.1, symbol list, word list, screens to capture) |

### The keyword list

`make-keywords.py` takes the 94 `keyword: true` entries of `lexicon/canonical.yaml` and `suggested.yaml` (29 canonical and 65 suggested). It merges them with every row of the generated dictionary 1, `Sources/GikhCore/Generated/CompiledKeywordTable.swift`. That table also holds the compound and `#` keywords, such as `״זיך` (Self), `פֿאַרן־שטעלן` (willSet) and `#אויב` (#if). The two sources agree on every shared keyword, giving 114 words. I used no PyYAML, which is not installed, only a small line parser of the flat entry list. Rerun the script with `python3 -I make-keywords.py` whenever the lexicon changes.

### The samples

The samples are real Mode B, written by `make-samples.py` with explicit code points.

- **Keywords.** They are written `«english»` in the script and replaced from the compiled keyword table, so their spelling is exactly the lexer's.
- **Names.** Names are Yiddish with ״ and ־, using lexicon words where the lexicon has them. The rest are placeholders for the sample only: `״גאַנצע־צאָל`, `״טאָפּל`, `״צושטאַנד`, `״ווערטיקאַלע־קופּע`, `.אָנהײב`, `דורכשניט`.
- **Bidi marking.** Each line is RLM, then the indentation, then RLI … PDI around the rest. LRI … PDI goes around the one LTR run, and FSI … PDI around each string literal.
- **Scalar check.** The script checks every scalar against the allowed set: ASCII, the Hebrew letters and ligatures, the 6 allowed points, maqaf and gershayim, ×, and the 5 markers. It also rejects presentation forms.
- **`fmt` gaps.** `gikh fmt` does not exist yet, so I settled two cases the design doc leaves open (lexer doc §10, W05):
  - A comment-only line is RLM + indentation + the comment, with no isolate.
  - A trailing comment comes after the line's closing PDI.
  - Blank lines are empty.

  The samples should be regenerated or reformatted with `gikh fmt` once W05 exists.

## Build

Command, run in the foreground in `.mode-a/viewer/`:

```
xcodegen generate && xcodebuild -scheme GikhViewer -configuration Debug -derivedDataPath .build/dd clean build
```

Final lines:

```
CodeSign /Users/yankee/Documents/Projects/gikh/.mode-a/viewer/.build/dd/Build/Products/Debug/GikhViewer.app
Validate /Users/yankee/Documents/Projects/gikh/.mode-a/viewer/.build/dd/Build/Products/Debug/GikhViewer.app
Touch /Users/yankee/Documents/Projects/gikh/.mode-a/viewer/.build/dd/Build/Products/Debug/GikhViewer.app
RegisterWithLaunchServices /Users/yankee/Documents/Projects/gikh/.mode-a/viewer/.build/dd/Build/Products/Debug/GikhViewer.app
** BUILD SUCCEEDED **
```

- **Exit status and warnings.** Exit status 0. There are **0 compiler warnings or errors** (`grep -cE '\.swift:[0-9]+:[0-9]+: (warning|error)'` on the full log gives `0`). The compile runs with `-warnings-as-errors -swift-version 6`.
- **The one `warning:` line.** The log has exactly one line containing `warning:`. It is the tooling message `appintentsmetadataprocessor … warning: Metadata extraction skipped, no AppIntents.framework dependency found`, which is not a compiler diagnostic. xcodebuild also printed the machine's usual CoreDevice/CoreSimulator plug-in noise.
- **The `.app`.** `/Users/yankee/Documents/Projects/gikh/.mode-a/viewer/.build/dd/Build/Products/Debug/GikhViewer.app`. It is ad-hoc signed (`Signature=adhoc`, identifier `org.gikh.example.viewer`), and `Contents/Resources/Keywords.txt` is bundled.
- **Full log.** `.mode-a/viewer/.build/build.log`.

## Highlighter harness

The harness was built with `swiftc -swift-version 6 -warnings-as-errors Sources/SyntaxHighlighter.swift Sources/KeywordList.swift Harness/main.swift -o .build/highlighter-harness`. It was run as `.build/highlighter-harness Resources/Keywords.txt Samples` and exited 0.

- **The 14 cases.** Each case checks the exact token text and class:
  - the markers, indentation and a keyword
  - a string with an interpolation
  - a line comment that contains a PDI
  - nested block comments
  - a ״ type name
  - a key path `/.`
  - division `\`
  - a `#` keyword next to a `#` + name
  - a raw string with `/(` as text
  - numbers (`12.5`, `0x1F`, `1e-3`, a tuple index)
  - a backticked keyword, `$0`, a `$` name and `״זיך`
  - an LRI run
  - a regex literal and `->`/`...`
  - a multi-line string
- **The 4 sample files.** On each file the tokens are in order, do not overlap, and leave only whitespace uncovered. Counts per class:

```
keywords loaded: 114
PASS ״הויפּט־בליק.gikh keyword=10 typeName=13 name=24 string=8 comment=0 number=2 punctuation=57 marker=77
PASS ״זאַך.gikh keyword=12 typeName=4 name=10 string=3 comment=2 number=3 punctuation=20 marker=48
PASS ״ליסטע.gikh keyword=18 typeName=11 name=42 string=0 comment=1 number=2 punctuation=88 marker=73
PASS ״ליסטע־אַפּ.gikh keyword=4 typeName=6 name=2 string=0 comment=1 number=0 punctuation=11 marker=30
ALL PASS (14 cases, 4 sample files)
```

Full output: `.mode-a/viewer/.build/harness.log`. These cases make a natural starting point for the locked W10.3 test.

## Risks for the later launch (not verifiable without the GUI)

1. **Markers are invisible: not verified.** CoreText does not draw default-ignorable characters, and markers also get the colour `.clear`. Whether TextKit 2 gives an isolate a zero-width glyph or a visible placeholder has not been seen. If one shows, the fix is a glyph-hiding step in the text layout, which is a bigger change.
2. **The right-to-left result is unconfirmed.** It depends on the paragraph style taking effect over the text view's own `baseWritingDirection`/`alignment`. Both are set to the same values. The trailing-comment lines, where the comment sits outside the RLI, may look different from the other lines.
3. **Hebrew in a monospaced font.** SF Mono has no Hebrew, so Hebrew falls back to a proportional font, and only spaces and Latin text are fixed width. Indentation should still line up, because it is made of spaces.
4. **`open -a` and the UTI.** Both depend on Launch Services knowing the app. The build registers it (`RegisterWithLaunchServices`), but if `.gikh` was earlier claimed by another app or a dynamic UTI, `DocumentGroup` might refuse the file. If so, run `lsregister -f` on the `.app`.
5. **Pane focus inside the text.** Clicking inside an `NSTextView` probably does not reach the SwiftUI tap gesture, so a pane is focused by clicking its header. `SCREENS.md` says so.
6. **`HSplitView` with a dynamic `ForEach`.** Adding and closing panes should work. Divider positions after add/close and the minimum widths were not seen.
7. **Sidebar layout.** The `.rightToLeft` layout direction on the sidebar list should right-align rows and flip the disclosure triangles. The focused-pane selection syncs back to the sidebar (`selectedFileURL`); a loop is prevented by not re-opening the file already in the focused pane. None of this was seen.
8. **The opening open panel.** A `DocumentGroup(viewing:)` app launched with no file shows the open panel. That is the expected macOS behaviour, but it was not observed here.
9. **Access to sibling files.** The app is not sandboxed: no entitlements, which matches the spikes. So the sidebar can read files next to the opened document. If W09 later requires the App Sandbox, the tree will need security-scoped access to the folder.

## Things I was unsure about

- **The keyword list's source.** The brief says the list comes from the `keyword: true` entries. Those alone miss the compound keywords (`״זיך`, `פֿאַרן־שטעלן`, `#אויב`, …), so I also merged the compiled table, which is generated from the same lexicon. Both sources agree.
- **The token classes.** I added `typeName` (a word starting with ״ or a Latin capital) and `marker` to the six required classes. Operators count as punctuation. A keyword word used as a name (for example the argument label `וווּ:` for `where:`) is coloured as a keyword. That is lexical, like the lexer, which leaves keyword-or-name to swift-syntax.
- **The bidi placement around comments and blank lines.** This is provisional, as described under "The samples".
- **I could not check the samples with the real transpiler.** `gikh transpile-for-build` ran on them and printed no error. I did not capture its exit status, and its output still looked like Mode B, so I did not treat it as evidence. The samples have not been parsed by swift-syntax.

VERDICT: BUILT, NOT LAUNCHED
