# Spikes — W01 toolchain risk spike

Fixtures that prove every build path and naming assumption before the transpiler is written.
Nothing here translates anything: the `.gikh` files hold Swift with English keywords and Yiddish
names. Since W04 the plugin and `gikh compile` read them as Mode B (docs/b-to-c.md §9.5): English
keywords and names pass through unchanged, and string interpolation is written Mode B's way, `/(`,
which B→C turns back into `\(`. Since W05 the six `.gikh` files are in fmt form (written by
`gikh fmt`, never by hand; docs/fmt-and-verify.md §8.3): every line carries its bidi markers, and
the build tools refuse a file that is not in build form. The Yiddish words are throwaway
placeholders, not lexicon entries.

This file is the **contract** between the fixtures and the checks `scripts/checks/W01.1.sh` … `W01.8.sh`. The checks are
written against this layout by a different agent from the one building the fixtures. If the
toolchain forces a change to the layout, change this file in the same commit and record why in
`DECISIONS.md`.

## Shared pieces (root package)

- **`GikhPlugin`**: a SwiftPM build-tool plugin product of the root package. For every `.gikh`
  file in the target it emits one `.swift` file into the plugin work directory by running the
  `gikh` executable. The generated file starts with a `#sourceLocation(file:line:)` directive that
  points at the absolute path of the `.gikh` file, line 1, followed by the file's B→C output.
- **`gikh transpile-for-build <input.gikh> <output.swift>`**: what the plugin runs.
- **`gikh compile <file.gikh> -o <executable>`**: for W01.5. Same conversion, then `swiftc`.
  Intermediate files go to a temporary directory, never next to the source.

## Fixtures

Every fixture's expected program output is in `expected-output.txt` in its directory.

| Directory | Kind | Proves |
|---|---|---|
| `Spikes/names/` | SwiftPM package, plain `.swift` sources | W01.1, W01.2, W01.3 |
| `Spikes/plugin-hello/` | SwiftPM package, one `.gikh` source | W01.4 |
| `Spikes/plugin-error/` | SwiftPM package, one `.gikh` source with a deliberate error | W01.7 (`swift build`) |
| `Spikes/compile-hello/` | a single `hello.gikh` | W01.5 |
| `Spikes/xcode-hello/` | xcodegen SwiftUI app, one `.gikh` source | W01.6 |
| `Spikes/xcode-error/` | xcodegen app, one `.gikh` source with a deliberate error | W01.7 (`xcodebuild`) |
| `Spikes/xcode-yiddish/` | xcodegen SwiftUI app with Yiddish product and target names | W01.8 |

### `Spikes/names/`

A package with exactly these three targets:

1. **`״פרוב־מאדול`** — a library. Its name has Hebrew letters, a leading ״ (U+05F4) and an
   internal ־ (U+05BE). It declares at least one `public` function.
2. **`״יסוד`** — a library whose only source line (ignoring blank lines and comments) is
   `@_exported import Foundation`.
3. **`פרוב`** — an executable. Its sources:
   - contain `import ״פרוב־מאדול` and `import ״יסוד`, and no `import Foundation`
   - call the public function from `״פרוב־מאדול`
   - use `Date` (deterministically, e.g. `Date(timeIntervalSince1970: 0)`)
   - declare a type `״דאטן` and contain, in one scope, the line `let דאטן = ״דאטן()` followed
     later by the line `let ב = ״דאטן()`, and use both values in the output

`swift build --package-path Spikes/names -Xswiftc -warnings-as-errors` succeeds, and running the
executable prints exactly `expected-output.txt`.

### `Spikes/plugin-hello/`

A package that depends on the root package by path (`../..`) and applies `GikhPlugin` to one
executable target named `hello`. That target's only source file is a single `.gikh` file. No
`.swift` file exists in the fixture apart from `Package.swift`. Building with `swift build
--package-path Spikes/plugin-hello` and running `hello` prints exactly `expected-output.txt`.
After the build, `git status --porcelain` is empty and no `.swift` file other than `Package.swift`
exists outside `.build/`.

### `Spikes/plugin-error/`

Same shape as `plugin-hello`, but the `.gikh` file has one deliberate compile error. The line with
the error ends with the comment `// DELIBERATE-ERROR` and is **not** line 1 (so the mapping is
really tested). `swift build` fails, and its output names `<file>.gikh:N` where N is that line.

### `Spikes/compile-hello/`

`hello.gikh`, a complete program. `gikh compile Spikes/compile-hello/hello.gikh -o <path>` produces
an executable that prints exactly `expected-output.txt`.

### `Spikes/xcode-hello/`, `Spikes/xcode-error/`, `Spikes/xcode-yiddish/`

Each has a `project.yml` for xcodegen and a `Sources/` directory holding exactly one `.gikh` file
and no `.swift` file. The generated `.xcodeproj` is gitignored. Each fixture has a `build.sh`
that takes no arguments, runs `xcodegen generate` and then `xcodebuild` with warnings as errors
and `-derivedDataPath <fixture>/.build/DerivedData`, prints the full `xcodebuild` output, exits
with `xcodebuild`'s status, and on success prints as its last line the absolute path of the built
`.app`.

- **`xcode-hello`**: a SwiftUI app showing a window. Its `.app` launches and stays running.
- **`xcode-error`**: the `.gikh` file has one deliberate error on a line that ends with
  `// DELIBERATE-ERROR` and is not line 1. `build.sh` fails, and its output names `<file>.gikh:N`.
- **`xcode-yiddish`**: a SwiftUI app whose target name and product name (`PRODUCT_NAME`, so the
  bundle is `<name>.app`) are Yiddish and include a leading ״ and an internal ־. It builds and
  launches.

## Shared helper

`scripts/launch-app.sh <path/to/App.app> <seconds> [<screenshot.png>]` launches the app, waits the
given number of seconds, fails if the process has exited, optionally saves a screenshot of the
app's window, quits the app, and exits 0 only if everything succeeded. It is reused by W04, W09
and W10.

## Stop criteria

W01.1–W01.4 and W01.6–W01.8 are _(stop)_ criteria: if one turns out to be impossible after
genuinely different attempts, the worker records every attempt (commands and exact errors) in
`evidence/W01/` and reports back, and the orchestrator escalates to the user. Do not weaken the
fixture to make it pass.
