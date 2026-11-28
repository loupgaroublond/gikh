# W09b Mode A: SwiftUI example app (RecipeBook)

## What the app does
RecipeBook is a small macOS SwiftUI recipe browser. A `NavigationSplitView` has a sidebar (searchable recipe list with a favorites filter, context-menu delete, a "Plate Studio" entry) and a detail pane. The recipe detail has a trimmed-circle time ring, difficulty badge, favorite star, and ingredient/step cards. An ingredient row pushes a detail page through `NavigationStack` and `navigationDestination`. A sheet `Form` creates or edits a recipe. Plate Studio is a drawing screen: a gradient plate, a custom animatable `Leaf` shape you drag, pinch to magnify the plate, long-press to spin it, matched-geometry color swatches, a bend slider, and a show/hide toggle with a transition.

## Files (/Users/yankee/Documents/Projects/gikh/.mode-a/swiftui/)
- 99 Sources/ContentView.swift
- 86 Sources/Models.swift
- 133 Sources/PlateStudioView.swift
- 14 Sources/RecipeBookApp.swift
- 105 Sources/RecipeDetailView.swift
- 87 Sources/RecipeEditorView.swift
- 67 Sources/RecipeStore.swift
- 109 Sources/Styling.swift
- 700 total
- project.yml (xcodegen; type application, platform macOS 27.0, Swift 6, warnings as errors, ad-hoc signing, GENERATE_INFOPLIST_FILE)
- CHECKLIST.md (W09b.1), SYMBOLS.md, WORDS.md (96 words, sorted case-insensitively), SCREENS.md (14 screens/features, W09b.9)

## Build
Command (foreground, from the project directory):

    xcodegen generate && xcodebuild -scheme RecipeBook -configuration Debug -derivedDataPath .build/dd build

Final lines:

    /Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/appintentsmetadataprocessor --too
appintentsmetadataprocessor[68549:19275288] Starting App Intents metadata extraction
appintentsmetadataprocessor[68549:19275288] warning: Metadata extraction skipped, no AppIntents.framework dependency fou
    ** BUILD SUCCEEDED **

Zero compiler warnings and zero errors (`grep -E "error:|warning:"` over the log finds only two non-source tool messages, see below). SWIFT_TREAT_WARNINGS_AS_ERRORS is on; the compile line contains `-warnings-as-errors -swift-version 6`.
App: /Users/yankee/Documents/Projects/gikh/.mode-a/swiftui/.build/dd/Build/Products/Debug/RecipeBook.app

## Not launched
The app was NOT launched and no screenshots were taken, as instructed. Build only.

## Notes and uncertainties
- Tool noise in the build log, not from the sources: Xcode's CoreDevice/CoreSimulator plug-in load errors ("CoreSimulator is out of date") and "appintentsmetadataprocessor: Metadata extraction skipped, no AppIntents.framework dependency found". Neither is a compiler warning.
- Line count is exactly 700 (the upper bound) including blank lines; I cut features (sorting, hint overlay, reset button) to fit.
- Identifiers: all are English words in camelCase. Framework-required names (`body`, `id`, `path(in:)`, `animatableData`, `rawValue`) are not in WORDS.md. Closure parameters I name (`state`, `value`, `phase`, `content`, `position`) are included. `ID` appears in `recipe(withID:)`. The generic parameter `Content` of `SectionCard` shares its name with SwiftUI's `ViewModifier.Content` typealias use in `CardStyle.body(content:)`.
- Unlabeled-looking constructs the transpiler must handle: trailing closures (`NavigationSplitView { } detail: { }`, `phaseAnimator(...) { } animation: { }`), `@Bindable var store = store` as a local in `body`, `ForEach($draft.ingredients) { $ingredient in ... }` (projected-value binding names), shorthand `$0`, implicit-member expressions (`.easy`, `.spring`), `\.self`, `\.offset`, `\.name`, `\.difficulty.rawValue` is not present (only `\.name` is passed to `ordered(by:)`), multi-line string-free interpolation (`"\(position + 1)"`), and the key path `\.dismiss` for `@Environment`.
- String literals "n" (keyboardShortcut) and SF Symbol names stay English; no regex literals, no selectors.
- User-visible strings are plain English and many are `LocalizedStringKey` literals (labels, titles), so the translator should translate them as text.
- `rawValue` is used for `Difficulty` (Int raw type); `Difficulty.id` returns it.

VERDICT: BUILT, NOT LAUNCHED
