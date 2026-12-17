# Installing and using Gikh @GIKH_VERSION@

Gikh (גיך) lets you write Swift programs in Yiddish. Your source files are `.gikh` files: Swift with
Yiddish keywords and names, written right to left. A build plugin turns them into Swift while the
normal Swift toolchain builds your project, so `swift build`, `xcodebuild` and Xcode work as usual.

Gikh comes in two parts from one release:

- **the `gikh` command**, installed with Homebrew: converts English Swift to Yiddish and back,
  formats and checks `.gikh` files;
- **the Swift package**, which your project depends on: the build plugin `GikhPlugin` and the
  Yiddish wrapper modules of Apple's frameworks.

The two need not be the same version: the build always uses the `gikh` inside the package version
your project pins. The two still meet, because the `gikh` command writes the files the build reads,
and the build accepts only files in its own `gikh fmt` form. Keep them at the same version. With
`--project`, `gikh to-yiddish`, `to-english` and `to-hybrid` warn (and only warn) when a
`Package.resolved` in the project directory or in its `.xcodeproj`/`.xcworkspace` pins another
version of the package; no other command checks.

## Requirements

- macOS 27 on Apple silicon, Xcode 27.2 or later (Swift 6.4; tested with Xcode 27.3), selected
  with `xcode-select`.
- Homebrew.
- XcodeGen for app projects: `brew install xcodegen`.
- Network access the first time a project resolves its packages (swift-syntax, Yams and
  swift-argument-parser are fetched from GitHub).

## 1. Install the command

```sh
brew tap @GIKH_TAP@ @GIKH_TAP_URL@
brew install @GIKH_TAP@/gikh
gikh --version          # prints: gikh @GIKH_VERSION@
```

The formula builds `gikh` from source with your Xcode; this takes about five minutes.

## 2. Write code

Start with an empty project directory. You write Swift in English as usual, in a directory that
is not a source directory of the project (here `english/`; keep it or delete it, but never let the
build see it), and convert it into the directory the build reads:

```sh
gikh to-yiddish english/ -o Sources/hello/ --project . --module hello     # SwiftPM (§3)
gikh to-yiddish english/ -o Sources/ --project . --module MyApp           # XcodeGen (§4)
```

- Each `X.swift` becomes `X.gikh` in the output directory, keeping subdirectories. The `.gikh`
  files are your project's source: build them, commit them.
- `--project .` reads the project dictionary `לעקסיקאן.yaml` in the project directory if there is
  one, and adds entries to it only when a name needs one (then commit it too). It cannot give a
  name a new word: every Yiddish name is made of words from Gikh's lexicon. `--module` is the
  target's name, and `--project` needs it.
- Names are translated word by word from Gikh's lexicon: `count` becomes `צאָל`, `CountView`
  becomes `״צאָל־בליק`. A word the lexicon does not know stays English, and
  `to-yiddish` warns: `warning: no lexicon word for "Counter"; it stays English in "CounterView"`.
  Prefer names made of common words (`count`, `text`, `list`, `item`, `title`, `date`, `value`,
  `window`, `view`, `file`, `name`, …) and rename what the warnings report, then convert again.
- String literals are not translated. Write the text your users see in Yiddish yourself.
- Read a `.gikh` file in English with `gikh to-english Sources/ -o /tmp/english --project . --module <TargetName>`.
- After editing a `.gikh` file by hand, run `gikh fmt Sources/` (it puts the file in the official
  form, which the build requires) and `gikh verify Sources/`.

## 3. A SwiftPM project

`Package.swift`:

```swift
// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "hello",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(url: "@GIKH_PACKAGE_URL@", from: "@GIKH_VERSION@"),
    ],
    targets: [
        .executableTarget(
            name: "hello",
            dependencies: [.product(name: "״יסוד", package: "gikh")],
            sources: ["."],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]),
    ]
)
```

with the `.gikh` files in `Sources/hello/`. Then `swift build` and `swift run hello`.

- `sources: ["."]` is needed: SwiftPM does not count `.gikh` files as sources by itself,.
- `plugins: [.plugin(name: "GikhPlugin", package: "gikh")]` runs the build plugin, which turns
  each `.gikh` file into Swift with the `gikh` of the package version you pin.
- `dependencies:` lists the wrapper module of each framework your files import (table in §5).
- `platforms: [.macOS("27.0")]` is needed: the package and its wrapper modules require macOS 27.
- SwiftPM prints `warning: no rule to process file '…/X.gikh'`; it is expected and harmless.
- The first `swift build` asks nothing; SwiftPM trusts plugins of packages you depend on.

## 4. An Xcode app project with XcodeGen

`project.yml`:

```yaml
name: MyApp
options:
  bundleIdPrefix: org.example
  deploymentTarget:
    macOS: "27.0"
packages:
  gikh:
    url: @GIKH_PACKAGE_URL@
    from: "@GIKH_VERSION@"
settings:
  base:
    SWIFT_VERSION: "6.0"
    CODE_SIGN_IDENTITY: "-"
    CODE_SIGN_STYLE: Manual
    DEVELOPMENT_TEAM: ""
    GENERATE_INFOPLIST_FILE: YES
    ENABLE_USER_SCRIPT_SANDBOXING: YES
targets:
  MyApp:
    type: application        # or `tool` for a command-line program
    platform: macOS
    sources:
      - path: Sources
        buildPhase: sources
    settings:
      base:
        EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"
        PRODUCT_BUNDLE_IDENTIFIER: org.example.myapp
    dependencies:
      - package: gikh
        product: ״גיך־ו״י
    buildToolPlugins:
      - plugin: GikhPlugin
        package: gikh
```

```sh
xcodegen generate
xcodebuild build -project MyApp.xcodeproj -scheme MyApp -configuration Debug \
    -destination platform=macOS -derivedDataPath DerivedData -skipPackagePluginValidation
```

The app is `DerivedData/Build/Products/Debug/MyApp.app`.

- `sources: - path: Sources, buildPhase: sources` puts the `.gikh` files in the target's sources
  build phase, where the plugin finds them.
- `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` keeps Xcode from handling `.gikh` files itself; the
  plugin turns them into Swift.
- `buildToolPlugins: GikhPlugin` runs the plugin for the target.
- `ENABLE_USER_SCRIPT_SANDBOXING: YES` is Xcode's default; the plugin works inside the sandbox.
- `CODE_SIGN_IDENTITY: "-"`, `CODE_SIGN_STYLE: Manual`, `DEVELOPMENT_TEAM: ""` sign the app ad hoc,
  so no Apple developer account is needed to build and run it on your own Mac.
- `GENERATE_INFOPLIST_FILE: YES` lets Xcode write the `Info.plist`; `SWIFT_VERSION: "6.0"` is the
  language mode of your own code.
- `-skipPackagePluginValidation` answers, on the command line, the question Xcode asks the first
  time: whether to trust the plugin. In the Xcode window, the first build stops with an error saying
  that GikhPlugin must be enabled; select the error in the Issue navigator and choose to trust and
  enable the plugin. Xcode may ask again after the package version changes.
- `-derivedDataPath DerivedData` keeps the build products next to the project, where the line
  below finds them; without it they go to `~/Library/Developer/Xcode/DerivedData/`.
- Target and product names may be Yiddish (`name: ״רעצעפּט־בוך`); keep the bundle identifier ASCII.
- Generate the project next to `project.yml` (the default), so that relative paths stay right.

## 5. The wrapper modules

A `.gikh` file imports the Yiddish module (`אימפּאָרט ״גיך־ו״י`, which `to-yiddish` writes for
`import SwiftUI`); the target depends on that module's product. A module brings in the modules
it builds on, and only those: the third column says which. A target that uses a module no listed
product brings fails with `error: unable to resolve module dependency: '_<name>'` (an internal
name of the module); add the module's product to `dependencies:`. For example, a command-line
program with ArgumentParser that also uses Foundation lists both `״אַרגומענט־צעגלידערער` and
`״יסוד`.

| Framework | Module and product | Also brings |
|---|---|---|
| Swift standard library | `״גיך` (every other module brings it; list it only when a target uses no other module) | |
| Foundation | `״יסוד` | Observation, Objective-C runtime |
| Observation | `״באַאָבאַכטונג` | |
| CoreGraphics | `״קערן־גראַפֿיק` | Foundation and what it brings |
| UniformTypeIdentifiers | `״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן` | Foundation and what it brings |
| Symbols | `״סימבאָלן` | Foundation and what it brings |
| SwiftUI | `״גיך־ו״י` | Foundation, Observation, CoreGraphics, UniformTypeIdentifiers, Symbols |
| Charts | `״דיאַגראַמען` | SwiftUI and what it brings |
| SwiftData | `״גיך־דאַטן` | Foundation, Observation |
| AppKit | `״אַפּ־כּלים` | Foundation, CoreGraphics, UniformTypeIdentifiers |
| ArgumentParser (swift-argument-parser) | `״אַרגומענט־צעגלידערער` | nothing but the standard library: add `״יסוד` for Foundation |
| Objective-C runtime | `״אָביעקטיװ־צע` | |

## 6. When the build fails

- **The first build is slow**: it fetches swift-syntax and compiles it and `gikh` inside your
  build directory. Measured on one Mac with the packages already cached: 30 to 65 seconds and 550
  to 750 MB per project; on a new machine the swift-syntax download comes first. Later builds are
  incremental.
- **`error: this file is not in gikh fmt form`**: run `gikh fmt` on the file.
- **`value of type … has no member '<Yiddish name>'`, or a Yiddish call that picks the wrong
  overload**: the wrapper modules cover a part of Apple's API so far, and `to-yiddish` translated
  a name the wrappers do not provide. In the `.gikh` file, write that one name in English
  (`צאָלן.keys`; for an argument label, the label alone, such as `id:` of SwiftUI's
  `List(_:id:)`), run
  `gikh fmt`, and build again. English names compile; they are the only English left in your
  Yiddish code, so keep them few. **This fix does not survive a reconversion**: see §7.
- **Errors point at your `.gikh` file and line**, in your Yiddish names, as Swift errors do.
- **`xcodebuild` says the package cannot be resolved**: check the network, then
  `rm -rf DerivedData` and build again.
- **`gikh compile` from Homebrew fails** with `no such module` for any program that imports a
  wrapper module: the installed `gikh` has no built wrapper library next to it, and its note about
  `swift build --product …` applies only inside a checkout of the Gikh package. Build with SwiftPM
  or Xcode (§3, §4) instead. `gikh compile` works for programs that import no wrapper module.

## 7. Known limits

These are limits of this release, not mistakes in your code.

- **Some names must stay English, and `to-yiddish` translates them anyway, mostly without a
  warning.** After converting, put these back in English in the `.gikh` file and run `gikh fmt`:
  - `main` of a custom entry point (`static func main()` in an `@main` type). Translated, it is
    silently ignored under ArgumentParser (its default `main` runs), or gives an error that asks
    for the very function you wrote in a plain `@main` type.
  - `CodingKeys`, the enum that renames JSON keys. Translated, it is silently ignored and the JSON
    keys are the Yiddish property names.
  - ArgumentParser option and flag names. The property name becomes the option (`--צאָל`). To get
    English options, give the name explicitly with `name: .customLong("count")` and
    `.customShort("c")`, and keep those two calls in English too: `to-yiddish` translates them as
    well.
- **A SwiftData `@Model` class may have Yiddish names.** The build gives the class and each
  persisted property an ASCII name for the store and keeps the Yiddish name in your code. Give
  every persisted `var` a type annotation (the build stops with a message otherwise), and write
  `#Index` and `#Unique` in English. A store written by a build with other names is not read
  back completely.
- **The wrapper modules cover part of Apple's frameworks** (what Gikh's own example programs use).
  Your first ordinary program will likely use something they lack; the build error names the
  Yiddish name `to-yiddish` gave it. Write that name in English (§6).
- **A round trip undoes every English name you kept.** `gikh to-english` followed by `gikh
  to-yiddish` translates the English names of this section and of §6 again, and the build breaks
  (or, for the names above, silently misbehaves) again. Once you work in the `.gikh` files, edit
  them and run `gikh fmt`; do not regenerate them from English. If you must, keep a list of the
  names you put back and apply it after every conversion.
- **Your own names must be made of lexicon words.** A name with a word Gikh's lexicon does not
  know stays English, and no project setting can give it a Yiddish word; rename it with common
  words (`Place` → `Location`).
- **No other version check** than the warning of `--project` (see the top of this page).
