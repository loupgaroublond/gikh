# Build log

Toolchain: installed exactly per INSTALL.md — `brew tap gikh-local/gikh ~/gikh-acceptance-20261216-224212/release/homebrew-gikh`, `brew install gikh-local/gikh/gikh` (`gikh --version` → `gikh 0.1.0`); each project depends on the package `file://~/gikh-acceptance-20261216-224212/release/gikh.git` from `0.1.0`. Xcode 27.3, XcodeGen from Homebrew (already installed).

All five programs were rebuilt from a clean `DerivedData` at the end with no errors, and every app was launched and seen to stay running.

## Build commands and products

### cli

```sh
cd cli
xcodegen generate
xcodebuild build -project cli.xcodeproj -scheme cli -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `cli/DerivedData/Build/Products/Debug/cli`

### recipes

```sh
cd recipes
xcodegen generate
xcodebuild build -project recipes.xcodeproj -scheme recipes -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `recipes/DerivedData/Build/Products/Debug/רעצעפּטן.app`

### charts

```sh
cd charts
xcodegen generate
xcodebuild build -project charts.xcodeproj -scheme charts -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `charts/DerivedData/Build/Products/Debug/װעטער־דיאַגראַמען.app`

### library

```sh
cd library
xcodegen generate
xcodebuild build -project library.xcodeproj -scheme library -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `library/DerivedData/Build/Products/Debug/ביבליאָטעק.app`

### viewer

```sh
cd viewer
xcodegen generate
xcodebuild build -project viewer.xcodeproj -scheme viewer -configuration Debug -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

Product: `viewer/DerivedData/Build/Products/Debug/גיך־לײענער.app`

## How the sources were produced

- English drafts live in `english/<program>/src/` (outside the five program directories). `english/tools/convert.sh <program> <module>` runs `gikh to-yiddish english/<program>/src/ -o <program>/Sources/ --project <program> --module <module>`, then applies `english/<program>/fixups.sed` (the English names that must stay, INSTALL.md §6/§7), then `gikh fmt` and `gikh verify`. The fixups file makes the reconversion reproducible despite the round-trip limit in §7.
- `english/tools/build.sh <dir> <scheme>` runs the two commands above (log to `<dir>/build.log`, deleted afterwards).
- No program directory contains `.swift` sources; all `.gikh` files pass `gikh verify`. No project dictionary (`לעקסיקאן.yaml`) was written for any program: every own name translated (identifiers were renamed to lexicon words until `to-yiddish` reported no untranslated own names).
- Detailed per-program notes (decisions, every English name kept and why, checks run): `english/<program>/NOTES.md`.

## Decisions

- Targets/schemes/modules are the ASCII directory names; the four apps have Yiddish `PRODUCT_NAME`s (so the app menu and window titles are Yiddish). System-provided menu items (About, Quit, …) come from macOS, which has no Yiddish localization.
- cli: the executable and command names are English (`cli`, `count`, …) because the user types them. ArgumentParser's fixed English help words (OVERVIEW, USAGE, “Show help information.”, “(default: …)”, usage-error phrases) are replaced with Yiddish in a custom `main`, keeping the standard layout. Usage errors are printed as one Yiddish line on stderr with exit status 1 (ArgumentParser's default would be 64 with several lines). JSON keys are the Yiddish property names.
- library: uses its own store name `org.example.library.store`, because the default store name collided with an unrelated pre-existing `Library.store` in `~/Library/Application Support` (that file was not changed). `--in-memory` / `LIBRARY_IN_MEMORY` give an in-memory store.
- charts: month labels use built-in Yiddish month tables (the Charts month format printed English); a test-only `CHARTS_SCREEN` environment variable picks the start screen.
- viewer: exported type `org.example.gikh.source` (conforms to source code and plain text); because this Mac already maps `.gikh` to another type, the document also accepts the type the system maps the extension to. Keywords resource: `viewer/Resources/keywords.txt` (107 keywords, extracted from `english/viewer/keywords-src/AllKeywords.swift` converted with `gikh to-yiddish`). Hidden `--self-test` launch argument runs the highlighter tests (9 cases pass). Sample project: `sample/` (from `english/sample-src/`).
- Shared template note: `english/tools/project-template.yml` originally used a `NAME` placeholder that a naive sed also hit inside `PRODUCT_NAME`; it was fixed to `@TARGET@` and each program's `project.yml` was checked.

## Checks not fully done

- recipes: only the start-up window was checked visually (no UI automation); detail, editor and Plate Studio were not exercised interactively.
- library: undo after delete was not conclusively confirmed (Edit ▸ Undo was enabled after a delete).
