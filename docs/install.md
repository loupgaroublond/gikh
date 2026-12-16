# Installing and using Gikh @GIKH_VERSION@

Gikh (גיך) lets you write Swift programs in Yiddish. Your source files are `.gikh` files: Swift with
Yiddish keywords and names, written right to left. A build plugin turns them into Swift while the
normal Swift toolchain builds your project, so `swift build`, `xcodebuild` and Xcode work as usual.

Gikh comes in two parts from one release:

- **the `gikh` command**, installed with Homebrew: converts English Swift to Yiddish and back,
  formats and checks `.gikh` files;
- **the Swift package**, which your project depends on: the build plugin `GikhPlugin` and the
  Yiddish wrapper modules of Apple's frameworks.

The two need not be the same version, and nothing checks that they are: the build always uses the
`gikh` inside the package version your project pins.

## Requirements

- macOS 27 on Apple silicon, Xcode 27.2 or later (Swift 6.4), selected with `xcode-select`.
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

You write Swift in English as usual, and convert it:

```sh
gikh to-yiddish Sources-en/ -o Sources/ --project . --module <TargetName>
```

- Each `X.swift` becomes `X.gikh` in `Sources/`. The `.gikh` files are your project's source:
  build them, commit them. You can delete the English copies.
- `--project .` reads and writes `לעקסיקאן.yaml`, the project dictionary, in the project directory
  (commit it too). `--module` is the target's name.
- Names are translated word by word from Gikh's lexicon: `count` becomes `צאָל`, `CountView`
  becomes `״צאָל־בליק`. A word the lexicon does not know stays English, and
  `to-yiddish` warns: `warning: no lexicon word for "Counter"; it stays English in "CounterView"`.
  Prefer names made of common words (`count`, `text`, `list`, `item`, `title`, `date`, `value`,
  `window`, `view`, `file`, `name`, …) and rename what the warnings report, then convert again.
- String literals are not translated. Write the text your users see in Yiddish yourself.
- Read a `.gikh` file in English with `gikh to-english Sources/ -o /tmp/english --project .`.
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

- `sources: ["."]` is needed: SwiftPM does not count `.gikh` files as sources by itself.
- `dependencies:` lists the wrapper module of each framework your files import (table in §5).
- SwiftPM prints `warning: no rule to process file '…/X.gikh'`; it is expected and harmless.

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

- `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` keeps Xcode from handling `.gikh` files itself; the
  plugin turns them into Swift.
- `-skipPackagePluginValidation` answers, on the command line, the question Xcode asks in its
  window the first time: whether to trust the plugin.
- Target and product names may be Yiddish (`name: ״רעצעפּט־בוך`); keep the bundle identifier ASCII.
- Generate the project next to `project.yml` (the default), so that relative paths stay right.

## 5. The wrapper modules

A `.gikh` file imports the Yiddish module (`אימפּאָרט ״גיך־ו״י`, which `to-yiddish` writes for
`import SwiftUI`); the target depends on that module's product. A module brings in the modules
it builds on (SwiftUI brings Foundation), so list only what your files import.

| Framework | Module and product |
|---|---|
| Swift standard library | `״גיך` (every other module brings it; list it only when a target uses no other module) |
| Foundation | `״יסוד` |
| Observation | `״באַאָבאַכטונג` |
| CoreGraphics | `״קערן־גראַפֿיק` |
| UniformTypeIdentifiers | `״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן` |
| Symbols | `״סימבאָלן` |
| SwiftUI | `״גיך־ו״י` |
| Charts | `״דיאַגראַמען` |
| SwiftData | `״גיך־דאַטן` |
| AppKit | `״אַפּ־כּלים` |
| ArgumentParser (swift-argument-parser) | `״אַרגומענט־צעגלידערער` |
| Objective-C runtime | `״אָביעקטיװ־צע` |

## 6. When the build fails

- **The first build is slow** (a few minutes): it compiles `gikh` and swift-syntax inside your
  build directory. Later builds are incremental.
- **`error: this file is not in gikh fmt form`**: run `gikh fmt` on the file.
- **`value of type … has no member '<Yiddish name>'`, or a Yiddish call that picks the wrong
  overload**: the wrapper modules cover a part of Apple's API so far, and `to-yiddish` translated
  a name the wrappers do not provide. In the `.gikh` file, write that one name in English
  (`צאָלן.keys`), run `gikh fmt`, and build again. English names compile; they are the only
  English left in your Yiddish code, so keep them few.
- **Errors point at your `.gikh` file and line**, in your Yiddish names, as Swift errors do.
- **`xcodebuild` says the package cannot be resolved**: check the network, then
  `rm -rf DerivedData` and build again.
